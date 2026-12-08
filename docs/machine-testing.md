# Test batteries

GolAberto uses [[../../../libraries/mecha/docs/machine-testing|Mecha's machine-test contract]] for generated, authored, SQL, and browser cases. An authored case has a stable identity, host, isolation declaration, and required oracle. Generated arrow coverage never replaces that oracle.

## Profiles and evidence

Checks run under standard `lint`, `test`, and `integrate` verbs rather than custom verbs:

- `./saytw lint` runs read-only static checks with no runtime I/O, including `test-lint` (`deno lint` on the test and battery helpers).
- `./saytw test` runs fast, offline, deterministic checks including `released-migrations`, `sofascore-schedule`, `mechaCoverage`, `route-localization`, `duckstream`, `cloudflare-policy`, and the surface/handler checks.
- `./saytw integrate` adds shared report output (`BATTERY_REPORT_DIR=.pronto/development/batteries`), `mechaSqlCoverage` (PGlite proof + Mecha's `check-sql.ts --native --replay`), `replay`, `check-acceptance`, `check-constraints`, `check-statistics-live`, and `visual`.

## Machine roots and SQL coverage

`tests/mecha-roots.json` supplies valid initial witnesses for `sofa_provider` and `sofa_resource` (`round` and `lineups` families, seated under `service`):

- `mechaCoverage` (`tests/mecha-coverage.test.ts`) exercises both reducers in-memory against their pure charts (`sofa_provider` `3/12`, `sofa_resource` `43/57`) and replays every generated `TestCase` from its initializer.
- `mechaSqlCoverage` runs `tests/mecha-coverage.integration.test.ts` on PGlite (covering both reducers and the `SofaRequestMachine` row machine), writes `.pronto/development/mecha-sql-coverage.json`, and replays the minimal arrow and rejection witnesses through Mecha's `check-sql.ts --native --replay` on Docker PostgreSQL + PLV8. Documented gaps remain where generic integer witnesses omit HTTP status codes `401`/`403`/`429` (`sofa_provider`), transient choice branches are exercised by `tests/sofascore-schedule.ts` (`sofa_resource`), or `sofa_request` has no seeded rows and `invoke` callbacks (`SofaRequestMachine`).
