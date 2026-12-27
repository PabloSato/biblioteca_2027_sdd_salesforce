#!/usr/bin/env python3
"""Mutation testing engine. Run it through scripts/gates/run-mutation.sh.

Input, .mutation/mutants.json:

{
  "only": [1],                          optional: run just these mutants
  "classes": [
    {
      "name": "TextNormalizer",         Apex class or trigger
      "tests": ["TextNormalizerTest"],  test classes that must detect its mutants
      "mutants": [
        {
          "id": 1,
          "line": 227,                  line where "original" starts
          "kind": "expression",         or "statement"
          "original": "token.endsWith('.')",
          "mutated": "false",
          "change": "a period no longer forces a capital"
        }
      ]
    }
  ]
}

All mutants go inside one copy of each class. Each one is switched on by its id, and there is
one copy of the tests per mutant that sets that id. Copy 0 is the control: no mutant on.
"""
import hashlib
import json
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

TARGET_ORG = "biblioteca"
WAIT_MINUTES = 30
POLL_SECONDS = 10
INPUT = Path(".mutation/mutants.json")
JOB = Path(".mutation/job.json")
RESULT = Path(".mutation/result.json")
# Outside .mutation: sf ignores every path that contains a dot folder.
WORK = Path("/tmp/biblioteca-mutation")
SWITCH = "MutationSwitch.active"

ANNOTATION = re.compile(r"@(?:isTest|testSetup)\b", re.I)
CLASS_ANNOTATION = re.compile(
    r"@isTest\b(?:\s*\([^)]*\))?\s+(?:(?:private|public|global|with|without|inherited|sharing)\s+)*class\b",
    re.I,
)
TEST_METHOD = re.compile(
    r"@(?:isTest|testSetup)\b(?:\s*\([^)]*\))?\s+(?:(?:private|public|global|static)\s+)*"
    r"void\s+\w+\s*\(\s*\)\s*\{",
    re.I,
)


def stop(message):
    sys.exit(f"MUTATION STOPPED: {message}")


# ---------- Input ----------


def load_input():
    if not INPUT.is_file():
        stop(f"{INPUT} does not exist.")
    try:
        data = json.loads(INPUT.read_text(encoding="utf-8"))
        classes = data["classes"]
        only = data.get("only")
        seen = set()
        for item in classes:
            if not item["tests"]:
                stop(f"{item['name']} has no test classes.")
            for mutant in item["mutants"]:
                number = mutant["id"]
                if not isinstance(number, int) or number < 1 or number in seen:
                    stop(f"mutant id {number!r} is repeated or is not a positive integer.")
                seen.add(number)
                if mutant["kind"] not in ("expression", "statement"):
                    stop(f"mutant {number}: kind must be expression or statement.")
                if mutant["original"] == mutant["mutated"] or not mutant["original"].strip():
                    stop(f"mutant {number}: original is empty or equal to mutated.")
                if not isinstance(mutant["line"], int) or not isinstance(mutant["change"], str):
                    stop(f"mutant {number}: line must be a number and change a text.")
    except (ValueError, KeyError, TypeError) as error:
        stop(f"{INPUT} is not valid: {error!r}")
    if only is not None:
        missing = set(only) - seen
        if missing:
            stop(f"'only' names mutants that do not exist: {sorted(missing)}")
        for item in classes:
            item["mutants"] = [m for m in item["mutants"] if m["id"] in only]
    classes = [item for item in classes if item["mutants"]]
    if not classes:
        stop("there are no mutants to run.")
    return classes


def find_source(name, suffixes=(".cls",)):
    if not re.fullmatch(r"\w+", name):
        stop(f"{name!r} is not a class name.")
    found = [f for s in suffixes for f in Path("force-app").rglob(name + s)]
    if len(found) != 1:
        stop(f"expected one file for {name} in force-app, found {len(found)}.")
    return found[0]


# ---------- Mutated copy ----------


def locate(source, mutant):
    lines = source.splitlines(keepends=True)
    line, original = mutant["line"], mutant["original"]
    if not 1 <= line <= len(lines):
        stop(f"mutant {mutant['id']}: line {line} does not exist.")
    first = sum(len(text) for text in lines[: line - 1])
    last = first + len(lines[line - 1])
    starts = [i for i in range(first, last) if source.startswith(original, i)]
    if len(starts) != 1:
        stop(f"mutant {mutant['id']}: original appears {len(starts)} times on line {line}, not once.")
    return starts[0], starts[0] + len(original)


def render(source, start, end, spans):
    """Source between start and end with the mutants of spans inside. Spans may be nested."""
    output, position = [], start
    pending = sorted(spans, key=lambda s: (s[0], -s[1]))
    while pending:
        begin, finish, mutants = pending.pop(0)
        inside = []
        while pending and pending[0][0] < finish:
            if pending[0][1] > finish:
                stop(f"mutants {mutants[0]['id']} and {pending[0][2][0]['id']} overlap in part.")
            inside.append(pending.pop(0))
        body = render(source, begin, finish, inside)
        if mutants[0]["kind"] == "expression":
            for mutant in reversed(mutants):
                body = f"({SWITCH} == {mutant['id']} ? ({mutant['mutated']}) : ({body}))"
        else:
            for mutant in reversed(mutants):
                body = f"{{ if ({SWITCH} == {mutant['id']}) {{ {mutant['mutated']} }} else {{ {body} }} }}"
        output += [source[position:begin], body]
        position = finish
    output.append(source[position:end])
    return "".join(output)


def mutate(source, mutants):
    spans = {}
    for mutant in mutants:
        spans.setdefault(locate(source, mutant), []).append(mutant)
    for group in spans.values():
        if len({mutant["kind"] for mutant in group}) > 1:
            stop(f"mutants {[m['id'] for m in group]} share a place but not a kind.")
    return render(source, 0, len(source), [(b, f, group) for (b, f), group in spans.items()])


# ---------- Temp project ----------


def copy_name(test_index, number):
    return f"MutationTest{test_index:02d}M{number:03d}"


def meta_of(path):
    return Path(f"{path}-meta.xml").read_text(encoding="utf-8")


def build(classes):
    """Returns the files to deploy (relative path -> text) and the test names, in order."""
    files = {}
    base = "force-app/main/default"
    tests = sorted({test for item in classes for test in item["tests"]})
    runs = {test: [0] for test in tests}
    for item in classes:
        path = find_source(item["name"], (".cls", ".trigger"))
        folder = "triggers" if path.suffix == ".trigger" else "classes"
        text = mutate(path.read_text(encoding="utf-8"), item["mutants"])
        files[f"{base}/{folder}/{path.name}"] = text
        files[f"{base}/{folder}/{path.name}-meta.xml"] = meta_of(path)
        for test in set(item["tests"]):
            runs[test] += [mutant["id"] for mutant in item["mutants"]]

    for index, test in enumerate(tests):
        path = find_source(test)
        source = path.read_text(encoding="utf-8")
        expected = len(ANNOTATION.findall(source)) - len(CLASS_ANNOTATION.findall(source))
        for number in runs[test]:
            name = copy_name(index, number)
            text, methods = TEST_METHOD.subn(
                lambda match, n=number: f"{match.group(0)} {SWITCH} = {n};", source)
            if methods == 0 or methods != expected:
                stop(f"{test}: {expected} test methods expected, {methods} recognised.")
            files[f"{base}/classes/{name}.cls"] = re.sub(rf"\b{test}\b", name, text)
            files[f"{base}/classes/{name}.cls-meta.xml"] = meta_of(path)

    meta = meta_of(find_source(tests[0]))
    files[f"{base}/classes/MutationSwitch.cls"] = (
        "public class MutationSwitch {\n  public static Integer active = 0;\n}\n")
    files[f"{base}/classes/MutationSwitch.cls-meta.xml"] = meta
    # New tests may use a factory that is not in the org yet.
    for factory in Path("force-app").rglob("TestDataFactory.cls"):
        files[f"{base}/classes/TestDataFactory.cls"] = factory.read_text(encoding="utf-8")
        files[f"{base}/classes/TestDataFactory.cls-meta.xml"] = meta_of(factory)

    project = json.loads(Path("sfdx-project.json").read_text(encoding="utf-8"))
    project["packageDirectories"] = [{"path": "force-app", "default": True}]
    files["sfdx-project.json"] = json.dumps(project, indent=2)
    return files, tests, runs


def write_project(files):
    if WORK.exists():
        shutil.rmtree(WORK)
    for name, text in files.items():
        target = WORK / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text, encoding="utf-8")


# ---------- Deploy ----------


def sf(*arguments):
    done = subprocess.run(["sf", "project", "deploy", *arguments, "--target-org", TARGET_ORG, "--json"],
                          cwd=WORK, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    try:
        return json.loads(done.stdout)
    except ValueError:
        stop(f"sf did not return JSON: {(done.stdout + done.stderr).strip()[:500]}")


def run_deploy(files, tests, runs):
    digest = hashlib.sha256(json.dumps(files, sort_keys=True).encode()).hexdigest()
    write_project(files)
    if JOB.exists():
        job = json.loads(JOB.read_text(encoding="utf-8"))
        if job["digest"] != digest:
            stop(f"deploy {job['id']} was launched with other mutants or code and is still pending. "
                 f"Wait for it, or cancel it and delete {JOB}.")
        print(f"== Resuming dry-run {job['id']} ==", flush=True)
    else:
        arguments = ["start", "--source-dir", "force-app", "--dry-run", "--async",
                     "--ignore-conflicts", "--test-level", "RunSpecifiedTests"]
        for index, test in enumerate(tests):
            for number in runs[test]:
                arguments += ["--tests", copy_name(index, number)]
        data = sf(*arguments)
        job = {"id": (data.get("result") or {}).get("id"), "digest": digest}
        if not job["id"]:
            stop(f"the deploy did not start: {data.get('message') or data}")
        JOB.write_text(json.dumps(job), encoding="utf-8")
        print(f"== Dry-run {job['id']} on {TARGET_ORG} ==", flush=True)

    limit = time.monotonic() + WAIT_MINUTES * 60
    while True:
        data = sf("report", "--job-id", job["id"])
        result = data.get("result") or {}
        if result.get("done"):
            RESULT.write_text(json.dumps(data, indent=2), encoding="utf-8")
            JOB.unlink()
            return result
        if not result:
            stop(f"could not read deploy {job['id']}: {data.get('message')}. Run it again to resume.")
        if time.monotonic() > limit:
            stop(f"deploy {job['id']} is still {result.get('status')} after {WAIT_MINUTES} minutes. "
                 "Run it again to resume; it does not launch another one.")
        time.sleep(POLL_SECONDS)


# ---------- Report ----------


def as_list(value):
    return value if isinstance(value, list) else [value] if value else []


def report(result, classes, tests, runs):
    details = result.get("details") or {}
    broken = as_list(details.get("componentFailures"))
    if broken:
        print("The copy does not compile, so no mutant was tested:")
        for failure in broken:
            line = int(failure.get("lineNumber") or 0)
            near = [m["id"] for c in classes if c["name"] == failure.get("fullName")
                    for m in c["mutants"]
                    if m["line"] <= line <= m["line"] + m["original"].count("\n")]
            print(f"  {failure.get('fullName')}:{line} {failure.get('problem')} | mutants there: {near}")
        stop("remove or correct those mutants and run it again. They do not count as killed.")

    outcome = {}
    for key in ("successes", "failures"):
        for item in as_list((details.get("runTestResult") or {}).get(key)):
            outcome.setdefault(item.get("name"), {"successes": [], "failures": []})[key].append(item)
    empty = {"successes": [], "failures": []}
    size = {}
    for index, test in enumerate(tests):
        control = outcome.get(copy_name(index, 0), empty)
        size[test] = len(control["successes"])
        for item in control["failures"]:
            print(f"  {test}.{item.get('methodName')}: {item.get('message')}")
        if control["failures"] or not size[test]:
            stop(f"the control of {test} is not green: without mutants its tests must pass.")
    print("Control: green, " + ", ".join(f"{test} {size[test]} tests" for test in tests))

    survivors, unclear, total = [], [], 0
    for item in classes:
        print(f"\n{item['name']}")
        for mutant in item["mutants"]:
            total += 1
            number, killers, locked, complete = mutant["id"], [], False, True
            for test in sorted(set(item["tests"])):
                run = outcome.get(copy_name(tests.index(test), number), empty)
                for failure in run["failures"]:
                    if "UNABLE_TO_LOCK_ROW" in (failure.get("message") or ""):
                        locked = True
                    else:
                        killers.append(f"{test}.{failure.get('methodName')}")
                complete &= len(run["successes"]) + len(run["failures"]) == size[test]
            if killers:
                more = f" and {len(killers) - 2} more" if len(killers) > 2 else ""
                state = "killed by " + ", ".join(sorted(killers)[:2]) + more
            elif locked or not complete:
                state = "UNCLEAR: " + ("record locks between tests" if locked else "tests missing")
                unclear.append(number)
            else:
                state = "SURVIVED"
                survivors.append(number)
            print(f"  {number:>3}  line {mutant['line']:<4} {mutant['change']} -> {state}")
    print(f"\nMutants: {total} | killed: {total - len(survivors) - len(unclear)} | "
          f"survived: {len(survivors)} {survivors} | unclear: {len(unclear)} {unclear}")
    print(f"Created {result.get('createdDate')} | started {result.get('startDate')} | "
          f"finished {result.get('completedDate')}")


def main():
    classes = load_input()
    files, tests, runs = build(classes)
    result = run_deploy(files, tests, runs)
    report(result, classes, tests, runs)


if __name__ == "__main__":
    main()