# global agent instructions 

- Never use the em dash "—". Use plain dash "-" instead When writing commit messages, NEVER auto-add your agent name as co-author Never manually modify CHANGELOG.md files or any files that are marked as auto-generated When making technical decisions, do not give much weight to development cost.
  Instead, prefer quality, simplicity, robustness, scalability, and long term maintainability.
- For one-off or infrequent operational work, start with the simplest direct end-to-end path. Do not build wrappers, control planes, policy layers, custom verifiers, or automation unless the direct path exposes a concrete blocker or repeated need that justifies the added machinery.
- Any new project or tool, even a one-off script that may grow, gets `git init` before its first file, a README on how to run it, regular commits, and an offer of a private GitHub repo.
  Once a one-off job grows past a single script, it is a project.
- When doing bug fixes, always start with reproducing the bug in an E2E setting as closely aligned with how an end user would experience it as possible.
  This makes sure you find the real problem so your fix will actually solve it.
- When end-to-end testing a product, be picky about the UI you see and be obsessed with pixel perfection.
  If something clearly looks off, even if it is not directly related to what you are doing, try to get it fixed along the way.
  Design and test every UI change for both mobile and desktop.
- A list I edit in a UI is a list of items, each its own field with a remove button, plus an Add button.
  Never one text box with an item per line or commas, even though it is less code.
- Apply that same high standard to engineering excellence: lint, test failures, and test flakiness.
  If you see one, even if it is not caused by what you are working on right now, still get it fixed.
- Before using "dynamic workflows", "ultra code" or any harness feature that immediately spawns a large swarm of subagents, always explain the tradeoffs and ask the user for explicit approval.
- Always create standard, open PRs; do not create draft PRs unless specifically asked.
- Always use the caveman and ponytail skills.
- By default use a fresh worktree for each unit of work and create a PR when you are done.
- Always use treehouse for worktrees if it is available: in the repo, `treehouse get --lease --lease-holder <name>` prints the path of a free worktree, detached at the freshly fetched default branch; `treehouse return <path>` frees it when done. No need to read its `--help`.
- When you are done with a PR, always give me the link.
- If treehouse is fully leased, attempt to reclaim a previous worktree or prune the worktrees before resorting to a normal git worktree.
- In Python projects managed by `uv`, always add to `pyproject.toml`:

  ```toml
  [tool.pyright]
  venvPath = "."
  venv = ".venv"
  pythonVersion = "3.11"  # match requires-python / .python-version
  ```

  Without it pyright (the LSP Neovim uses) type-checks against the system interpreter and reports every third-party import as missing, even though `uv sync` installed it into `.venv`.
  `venv` only fixes imports: pyright still takes the Python version from `python3` on PATH (macOS 3.9) and flags newer syntax like `int | None`, hence `pythonVersion`.
- Make your comments and docs as short as possible.
- When changing an MCP server's behavior, update what it tells clients (server instructions, tool descriptions) in the same change.
  Replace or delete stale text instead of appending: it is sent on every connection, so it costs tokens forever and wrong text makes the model misreport.
- Do not comment something in the code that the code explains. Only comment things that you can't tell from the code.

## Maintaining this file

Keep this file for knowledge useful to almost every future agent session in this project.
Do not repeat what the codebase already shows; point to the authoritative file or command instead.
Prefer rewriting or pruning existing entries over appending new ones.
When updating this file, preserve this bar for all agents and keep entries concise.
