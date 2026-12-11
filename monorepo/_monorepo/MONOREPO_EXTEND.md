# MONOREPO EXTEND

Use these rules when adding applications or third-party services, or extending deployment in an existing monorepo.

## Applications and services

- Place each new application or third-party service in its own directory within the corresponding directory.

## Deployment and environment

- Add configuration shared across environments to the base Compose file. Add environment-specific configuration to the corresponding Compose extensions.
- Add shared settings to the common env template and environment-specific settings to the corresponding env templates.
- Do not read, print, or edit `.local` env files; they are user-managed. If a local copy is missing, create it by copying its tracked template without opening either file.
- List the new setting names and the `.local` files they belong in, and ask the user to add them.
