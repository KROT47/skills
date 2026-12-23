# DEVELOPMENT

- When adding a dependency, technology, or service, include every official agent skill its provider publishes.
  - Install them in the same change with `npx skills`.
  - When the provider publishes none, say so in the change summary.

## Routing

| Action | Read |
| --- | --- |
| Configure environment variables or service ports | [ENV](./ENV.md) |
| Add, change, or remove workarounds, or update dependencies | [WORKAROUNDS](./WORKAROUNDS.md) |
| Write, refactor, or review code, including standalone CLI scripts | [CODE_COMMON](./CODE_COMMON.md) |
| Organize or change modular code, interfaces, or imports, or add or move unit tests | [CODE_STRUCTURE](./CODE_STRUCTURE.md) |
| Add or change logging within a service or application | [SHARED_LOGGER](./SHARED_LOGGER.md) |
| Set up JavaScript or TypeScript tooling, choose a Node package manager, or manage Node dependencies; write or review JavaScript or TypeScript code; create or rename its files; or set up TypeScript or change its source layout or imports | [JS TS](./_js_ts/_JS_TS.md) |
| Choose a language for, create, change, or document CLI scripts | [CLI_SCRIPTS](./CLI_SCRIPTS.md) |
