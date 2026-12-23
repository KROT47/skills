# JS TS FILE NAMING

Apply these rules when creating or renaming a JavaScript or TypeScript file.

| File | Name | Example |
| --- | --- | --- |
| A React component, named exactly as the component it exports | PascalCase | `AppHeader.tsx` exports `AppHeader` |
| A TypeScript type, named exactly as the type it exports | PascalCase | `UserProfile.ts` exports `type UserProfile` |
| A class, named exactly as the class it exports | PascalCase | `ApiError.ts` exports `class ApiError` |
| A file of a CLI script | `snake_case` | `read_logs.ts`, see [CLI SCRIPTS](../CLI_SCRIPTS.md) |
| Any other file | camelCase | `useTheme.ts`, `parseDate.ts` |

- **One main export:** Name the file after its main component, type, or class even when it also exports parts or types that only serve it. `ApiError` and `ApiErrorCode` go in `ApiError.ts`.
- **Several equal exports:** Use camelCase, even when one of them is a type or a class. A file that holds only types may take the name of its main type.
- **Exact export name:** A file name that exactly matches an export is valid even when that name follows no style from the table, such as `assign_excessivelyDeep.ts`.
- **Suffixes:** Apply the table to the name before the first dot. Keep what follows it, such as `.test.ts`, `.web.tsx`, `.config.ts`, or `.d.ts`.
- **Names set by a tool:** Keep the names that a framework or a tool requires or generates, such as routes (`[userId].tsx`, `__root.tsx`) and generated files.
- **Older files:** Use the table for new files even when the files around them are named in another style. Only an explicit rule of the project overrides it.
