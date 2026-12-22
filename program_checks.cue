package golaberto

import pronto "github.com/bonisoft3/pronto"

loop: surface: checks: "hosted-verification-dom": {
	verb: "test"
	unit: {files: ["tests/verify-dom_test.ts"], seeded: false}
	cmds: ["\((pronto.#Platform & {tree: "pronto"}).rule); deno test --config ($pronto | path join deno.json) --lock ($pronto | path join deno.lock) --frozen --allow-read --allow-env tests/verify-dom_test.ts"]
	note: "hosted standings proof identifies real template rows across goal changes and rejects document reloads"
}

_dependencyTest: "mise exec -- deno run --no-config --allow-read --allow-write --allow-run=mise tests/dependency-test.ts"

_authored: "route-localization": {
	files: "tests/route-localization.ts"
	note:  "every site route has all six language addresses and preserves its record parameters"
}

_testSuites: tests: "released-migrations": {
	env: ["BATTERY_REPORT_DIR"]
	seeded: false
	srcs: [for f in _batteryInputs {f}, "migrations/**", ".pronto/database/pgroll/**", ".pronto/shell/index.json", "rules/sofascore/**"]
	files: ["tests/released-migrations.ts"]
	do: "\(_battery.check); deno test \(_battery.flags) --unstable-raw-imports --allow-read --allow-env tests/released-migrations.ts"
	note: "the actors step and the engine migrations keep the bytes a live database ran"
}

_authored: "archive-controls": {
	files: "tests/archive-controls.ts"
	note:  "calendar and round filters in the actual handler cage"
}

loop: surface: checks: "hosted-verification": {
	verb: "test"
	unit: {files: ["tests/verify_test.ts"], seeded: false}
	cmds: ["\((pronto.#Platform & {tree: "pronto"}).rule); deno test --config ($pronto | path join deno.json) --lock ($pronto | path join deno.lock) --frozen --allow-read --allow-write --allow-env tests/verify_test.ts"]
	note: "hosted statistics fixtures retract after publication failure or a lost insert response and preserve concurrent edits"
}

_authored: "match-score": {
	files: "tests/match-score.ts"
	note:  "final scores include extra-time goals and retain separate shootout results"
}

_authored: "geography-label": {
	files: "tests/geography-label.ts"
	note:  "geography translations preserve aliases, suffixes and explicit empty labels"
}

_authored: "player-csv": {
	files: "tests/player-csv.ts"
	note:  "bounded exports retain CSV quoting and reject spreadsheet formulas"
}

_authored: "editing-controls": {
	files: "tests/editing-controls.ts"
	note:  "native CRUD controls preserve typed values, bounded choices, editor gating and refused edits"
}

loop: surface: checks: "player-standalone": {
	verb: "test"
	unit: {files: ["tests/player-standalone.ts"], seeded: false}

	cmds: ["\(_dependencyTest) --no-config --unstable-sloppy-imports --no-lock --allow-read tests/player-standalone.ts"]
	note: "standalone migrations retain public player reads and their aggregate semantics"
}
