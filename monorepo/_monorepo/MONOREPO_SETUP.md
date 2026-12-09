# MONOREPO SETUP

## Documentation

- Update README file accordingly when setting up a monorepo:
  - Use separate section for each environment: `Development`, `Production`, `Staging`. With 2 subsections for each:
    - `Setup` - how to initialize project
    - `Run` - how to run project
  - Add section `Tests` - how to run tests (leave empty if tests run is not defined yet).

## Setup

Run [monorepo_setup.sh](../scripts/monorepo_setup.sh) from the monorepo root only when the user explicitly asks to initialize a monorepo, set up a monorepo, or make an equivalent request.
