"use strict";

// Carga y limpia los datos de ejemplo de data/sample/ en la org `biblioteca`.
// Uso: node scripts/sample-data.js load|clean

const fs = require("fs");
const os = require("os");
const path = require("path");
const { spawnSync } = require("child_process");

const ORG = "biblioteca";
const SAMPLE_DIR = path.join(__dirname, "..", "data", "sample");
const PLAN_FILE = path.join(SAMPLE_DIR, "sample-plan.json");
const IDS_FILE = path.join(SAMPLE_DIR, "loaded-ids.json");

function runSf(args) {
  const res = spawnSync("sf", [...args, "--target-org", ORG, "--json"], {
    encoding: "utf8",
    maxBuffer: 64 * 1024 * 1024
  });
  let json = null;
  try {
    json = JSON.parse(res.stdout);
  } catch (e) {
    json = null;
  }
  if (res.error) {
    return { ok: false, error: res.error.message };
  }
  if (res.status !== 0) {
    const message =
      json && json.message
        ? json.message
        : (res.stderr || res.stdout || "").trim();
    return { ok: false, error: message };
  }
  if (!json) {
    return { ok: false, error: (res.stderr || res.stdout || "").trim() };
  }
  return { ok: true, result: json.result };
}

function writeIds(entries) {
  fs.writeFileSync(IDS_FILE, JSON.stringify(entries, null, 2) + "\n");
}

function resolveRefs(records, idsByRef) {
  return records.map((record) => {
    const resolved = {};
    for (const [key, value] of Object.entries(record)) {
      if (typeof value === "string" && value.startsWith("@")) {
        const refId = value.slice(1);
        if (!idsByRef.has(refId)) {
          throw new Error(`Referencia sin resolver: @${refId}`);
        }
        resolved[key] = idsByRef.get(refId);
      } else {
        resolved[key] = value;
      }
    }
    return resolved;
  });
}

function load() {
  if (fs.existsSync(IDS_FILE)) {
    console.log(
      "Los datos de ejemplo ya están cargados (existe data/sample/loaded-ids.json). No se ha cargado nada."
    );
    return 0;
  }

  const plan = JSON.parse(fs.readFileSync(PLAN_FILE, "utf8"));
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "sample-data-"));
  const entries = [];
  const idsByRef = new Map();
  let failure = null;

  try {
    for (const step of plan) {
      const objectName = step.sobject;
      try {
        const data = JSON.parse(
          fs.readFileSync(path.join(SAMPLE_DIR, step.files[0]), "utf8")
        );
        const resolved = { records: resolveRefs(data.records, idsByRef) };
        const tmpFile = path.join(tmpDir, `${objectName}.json`);
        fs.writeFileSync(tmpFile, JSON.stringify(resolved, null, 2));
        const res = runSf(["data", "import", "tree", "--files", tmpFile]);
        if (!res.ok) {
          throw new Error(res.error);
        }
        for (const item of res.result) {
          entries.push({
            type: item.type,
            refId: item.refId,
            id: item.id
          });
          idsByRef.set(item.refId, item.id);
        }
        writeIds(entries);
      } catch (e) {
        failure = { objectName, message: e.message };
        break;
      }
    }
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }

  if (failure) {
    console.error(`La carga ha fallado en ${failure.objectName}:`);
    console.error(failure.message);
    if (entries.length > 0) {
      console.error(
        `Se han guardado los Ids de los ${entries.length} registros creados en data/sample/loaded-ids.json. Ejecuta "node scripts/sample-data.js clean" para quitarlos.`
      );
    } else {
      console.error(
        "No se ha creado ningún registro. Puedes volver a cargar cuando lo hayas resuelto."
      );
    }
    return 1;
  }

  console.log(
    `Datos de ejemplo cargados: ${entries.length} registros. Ids guardados en data/sample/loaded-ids.json.`
  );
  return 0;
}

function clean() {
  if (!fs.existsSync(IDS_FILE)) {
    console.log(
      "No hay datos de ejemplo cargados (no existe data/sample/loaded-ids.json). No se ha borrado nada."
    );
    return 0;
  }

  const pending = JSON.parse(fs.readFileSync(IDS_FILE, "utf8"));
  let deleted = 0;
  let skipped = 0;

  const stop = (header, message) => {
    console.error(header);
    console.error(message);
    console.error(
      `Quedan ${pending.length} Ids en data/sample/loaded-ids.json. Vuelve a ejecutar "node scripts/sample-data.js clean" cuando se haya resuelto.`
    );
    return 1;
  };

  while (pending.length > 0) {
    const objectName = pending[pending.length - 1].type;
    let start = pending.length - 1;
    while (start > 0 && pending[start - 1].type === objectName) {
      start--;
    }
    const group = pending.slice(start);
    const idList = group.map((entry) => `'${entry.id}'`).join(",");
    const query = runSf([
      "data",
      "query",
      "--query",
      `SELECT Id FROM ${objectName} WHERE Id IN (${idList})`
    ]);
    if (!query.ok) {
      return stop(
        `La limpieza se ha parado al consultar ${objectName}:`,
        query.error
      );
    }
    const existing = new Set(query.result.records.map((r) => r.Id));

    for (let i = pending.length - 1; i >= start; i--) {
      const entry = pending[i];
      const matches = [...existing].some(
        (id) => id === entry.id || id.slice(0, 15) === entry.id.slice(0, 15)
      );
      if (!matches) {
        pending.splice(i, 1);
        skipped++;
        writeIds(pending);
        continue;
      }
      const res = runSf([
        "data",
        "delete",
        "record",
        "--sobject",
        objectName,
        "--record-id",
        entry.id
      ]);
      if (!res.ok) {
        return stop(
          `La limpieza se ha parado al borrar ${objectName} ${entry.id}:`,
          res.error
        );
      }
      pending.splice(i, 1);
      deleted++;
      writeIds(pending);
    }
  }

  fs.rmSync(IDS_FILE, { force: true });
  console.log(
    `Datos de ejemplo borrados: ${deleted} registros borrados y ${skipped} que ya no existían. Fichero de Ids eliminado.`
  );
  return 0;
}

function main() {
  const option = process.argv[2];
  if (process.argv.length !== 3 || (option !== "load" && option !== "clean")) {
    console.error("Uso: node scripts/sample-data.js load|clean");
    return 1;
  }
  return option === "load" ? load() : clean();
}

process.exitCode = main();
