---
name: start
description: Resume work after a /clear. Reads .claude/status.md and continues exactly where the branch left off — no need to re-explain context. Use at the start of any session, or when the user says "start", "go", "sigue", or "lee el status".
---

Resume the branch from its persisted state. Read `.claude/status.md` first, then route:

- **`In definition`**: Phase 1 isn't finished. Continue with the `definir` skill, keeping the existing spec instead of starting over.
- **`In progress` with an empty `Current task:`**: the spec is approved and there is no plan yet. Load the `planear` skill.
- **`In progress` with `Current task:` pointing to `NN-mutation`**: stop before loading anything. Tell the owner that the mutation task is next, that the recommended model is Opus because it has to judge each survivor, and which model you believe you are. Wait for the go-ahead, then load the `ejecutar` skill.
- **`In progress` with any other `Current task:`**: load the `ejecutar` skill for that task.
- **`On review`**: load the `ejecutar` skill. It handles the owner's pending setup.
- **`Complete`**: the branch is done. Say so and remind the owner to push and open the PR; don't invent new work.
- **No `.claude/status.md`, or no active branch**: there is no work in progress. Say so and suggest `/definir`.

Trust the status pointer: read nothing else before loading the skill.
