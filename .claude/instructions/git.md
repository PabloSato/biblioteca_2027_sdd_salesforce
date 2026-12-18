## Git

- Never commit to `main` directly. One branch per feature.
- Branch names, kebab-case: `feat/<desc>`, `fix/<desc>`, `chore/<desc>`, `docs/<desc>`.
- Conventional Commits: `type(scope): summary`, imperative mood, subject ≤ 72 chars.
  Types: `feat`, `fix`, `chore`, `refactor`, `docs`, `style`, `test`.
  In Phase 3 the scope is the task: `feat(01-text-normalizer): normalize leading articles`.
- **Atomic commits**: one logical change each. Commit at the end of every completed step.
- Never commit `.env`, secrets, `node_modules/`, `.sfdx/`, `.sf/` or build output. Verify
  `.gitignore`.
- **Never `git push`.** The owner pushes and opens the PR. Never rewrite history.
- The reference branch is `develop`, not `main`: new feature branches start from `develop`
  and their PR targets `develop`.
- Committing while uncommitted `force-app/` work is in the tree:
  `require-clean-force-app.sh` blocks it; with owner approval,
  `git stash push --include-untracked -- force-app`, commit, then `git stash pop`.
- For large changes, show the diff summary before committing.
- No attribution in commits: no `Co-Authored-By:` trailer, no "Generated with Claude Code" line, no session URL. The commit message is only the Conventional Commit.
