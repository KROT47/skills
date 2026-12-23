# JS TS FILE NAMING

Apply these rules when creating or renaming a JavaScript or TypeScript file.

| File | Name | Example |
| --- | --- | --- |
| A React component, named exactly as the component it exports | PascalCase | `AppHeader.tsx` exports `AppHeader` |
| A TypeScript type, named exactly as the type it exports | PascalCase | `UserProfile.ts` exports `type UserProfile` |
| A file of a CLI script | `snake_case` | `read_logs.ts`, see [CLI SCRIPTS](../CLI_SCRIPTS.md) |
| Any other file | camelCase | `useTheme.ts`, `parseDate.ts` |

- **Suffixes:** Apply the table to the name before the first dot. Keep what follows it, such as `.test.ts`, `.web.tsx`, `.config.ts`, or `.d.ts`.
- **Names set by a tool:** Keep the names that a framework or a tool requires or generates, such as routes (`[userId].tsx`, `__root.tsx`) and generated files.
- **Older files:** Use the table for new files even when the files around them are named in another style. Only an explicit rule of the project overrides it.
