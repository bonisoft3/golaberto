package golaberto

import (
	"strings"

	pronto "github.com/bonisoft3/pronto"
)

_battery: pronto.#Battery & {configs: ["$pronto deno.json", "$omnishell test deno.json", "$mecha packages mecha-edge deno.json", "$mecha packages mecha-browser cluster.deno.json", "$mecha packages machine-test deno.json", "tests deno.json"]}
loop: surface: sayYaml: say: test: jobs: 8
// Each container check can build and import a full stack on the same worker.
loop: surface: sayYaml: say: integrate: jobs: 1

loop: surface: checks: "test-lint": {
	verb: "lint"
	cmds: ["mise exec -- deno lint tests/battery.ts tests/db-pglite.ts tests/directories.test.ts tests/screens.test.ts tests/mecha-coverage.test.ts tests/mecha-coverage.integration.test.ts tests/released-migrations.ts tests/sofascore-schedule.ts tests/sql-battery.test.ts"]
	note: "test infrastructure and battery helpers stay lint-clean without runtime I/O"
}

loop: surface: checks: "sql-battery": {
	verb: "test"
	cmds: ["\(_battery.rule); \(pronto.#DenoGate) test test --node-config \(_battery.flags) --unstable-raw-imports --allow-sys=homedir tests/sql-battery.test.ts"]
	note: "GolAberto schema constraints, parity reads, odds history, community policies and SofaScore domain SQL in PGlite"
}

loop: surface: checks: "mechaCoverage": {
	verb: "test"
	cmds: [_, "\(_battery.rule); with-env {MECHA_COVERAGE_SOURCE: '.pronto/development/mecha-coverage.json'} { \(pronto.#DenoGate) test test \(_battery.flags) --unstable-raw-imports tests/mecha-coverage.test.ts }"]
	note: "GolAberto reducers tour their declared charts and replay concrete cases from their initializers"
}

for name, group in _authored {
	loop: surface: checks: (name): {
		unit: {files: strings.Fields(group.files), seeded: false}
		verb: "test"
		cmds: ["\(_battery.rule); \(pronto.#DenoGate) test test \(_battery.flags) --unstable-raw-imports \(group.files)"]
		note: group.note
	}
}
_authoredFiles: strings.Join([for group in _authored {group.files}], " ")

_authored: directories: {
	files: "tests/directories.test.ts"
	note:  "catalogue and directory filters run against mounted screens and tab machines"
}
_authored: screens: {
	files: "tests/screens.test.ts"
	note:  "mounted screen rendering, filters, localization, and refusal state machines"
}

loop: surface: sayYaml: say: setup: rulemap: "battery-dependencies": priority: 3
loop: surface: sayYaml: say: setup: rulemap: "battery-dependencies": cmds: [{
	do: "mise exec -- deno install --frozen --config tests/deno.json --lock tests/deno.lock"
}, {
	do: "\(_battery.rule); deno cache --check \(_battery.flags) --unstable-raw-imports \(_authoredFiles)"
}]

loop: surface: checks: "mechaLocalCoverage": {
	verb:     "test"
	priority: -1
	cmds: [
		_,
		"\(_battery.rule); let z3 = (run-mise which z3 --tool github:Z3Prover/z3@z3-4.15.4 | str trim); with-env {MECHA_Z3_EXECUTABLE: $z3, MECHA_SQL_SOURCE: '.pronto/development/mecha-local-coverage.json'} { \(pronto.#DenoGate) test test \(_battery.flags) $'--allow-run=cue,($z3)' tests/mecha-coverage.integration.test.ts }",
	]
}

code: state: guardBoundaries: [{
	id: "provider-pauses-on-auth-refusal"
	machine: "sofa_provider"
	phase: "open"
	event: "refused"
	branch: {state: "judged", key: "always"}
	index: 0
	field: "status"
	cel: "this.status == 401 || this.status == 403"
	direction: 1
	payload: until: 0
}]

_batteryInputs: ["tests/battery.ts", "tests/deno.json", "tests/deno.lock"]
_testSuites:    pronto.#TestSuites
loop: surface: checks:   _testSuites.checks
build: project: targets: _testSuites.targets
