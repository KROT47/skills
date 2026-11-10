# CLI SCRIPTS

## Scope

This document applies **only to standalone CLI scripts**, including shell, TypeScript, and Python utilities. The layout rules also apply to helper modules and tests for these CLI utilities.

**TypeScript/JavaScript application code, configuration, build tooling, bundler plugins, and application tests with their helpers are outside this document's scope.** A `scripts` entry in `package.json` or execution through Node/Yarn does not make that code a CLI script under these rules. Follow the conventions of the relevant application for its structure.

## Files and execution

Lay out CLI utilities like this:

```
<repository>/
  scripts/                      # every shell command for this scope goes here
    <command>.sh                # place global shell command a user should run here
                                #  - use as wrapper to call utils/ and tests/ from it or use as standalone command (to use shebang is ok)
    utils/                      # place all utility scripts here; keep each one atomic and reusable
      <module>.<ext>            # write script in any suitable language best for the task (.sh, .py, .ts, ...)
                                #  - prefer common code language used in the project
      <scope>/                  # prefer to nest utility scripts deeper
                                #  - group them by same scope or domain when scripts count for same scope count exceeds 1
    tests/                      # tests for scripts go here
    <scope>/                    # prefer to group commands by scope using same `scripts/` layout
  <path-to-service>/scripts/    # same `scripts/` layout for services scope
```

- Leave dependency, vendor, and generated files where the project already keeps them.
- Keep status, logs, stop, backup, and restore as shell commands in this layout.
- When moving files, keep the working directory, configuration, and data behavior. Move the scope named in the task.
- Name files in `snake_case` with the extension of their language. Keep the agreed name of an existing public service command.
- Resolve paths from the script file, so the command works from any working directory. Show that directory in the command: `./scripts/<command>.sh` from the repository root, or `cd services/<service>` and then the service-local command.

## Simplicity and responsibility

- Keep scripts minimal and perform the work in as few steps as necessary.
- Extract separate utility scripts only for independent operations with clear responsibilities, inputs, and results. Group related operations in subdirectories by purpose.
- Add a separate command when it is useful to run, test, review, and maintain on its own. Keep an algorithm step or a small function inside that command.
- Keep helper functions inside the script or a shared importable module in `utils/`. The shell script in `scripts/` is the command a user runs.
- Keep simple work in the shell command. When the work needs TypeScript, put that implementation in `utils/` and call it from the shell command. An agent uses the same split and may run the utility in `utils/` directly. Change a script's language when the task asks for that change.
- The goal is to separate meaningful operations and simplify maintenance.

## Confirmation and input

- **One explicit confirmation is enough for the entire scope shown for the current run, including helpers.** Before making changes, briefly show the target and actions, including access, downloads, and persistent settings. After consent, do not ask again at every step; a refusal ends the run without changes.
- Do not silently expand the confirmed scope. If a conflict arises or a different action is needed, stop and explain the next step.
- Validate required input before dependent requests and changes, and non-secret parameters before requesting keys. Show the default in the prompt; Enter selects it. Retry invalid interactive input in place; an invalid CLI argument ends the command with guidance.
- Reuse existing settings and completed steps on subsequent runs; do not overwrite data or keys or create duplicates. Do not expose secrets in logs, argv, or documentation.

## Output and documentation

- By default, show only the required input, significant result, and next action. Omit successful internal checks and repeated summaries; provide details through `--check`/`--verbose`.
- Errors must explain the cause and how to continue. Do not proceed with dependent steps or print the full inventory after a single blocker.
- Keep the README to brief prerequisites, a command, and the next step. Explain mechanics in the header/`--help`, and link to canonical documentation for processes.
