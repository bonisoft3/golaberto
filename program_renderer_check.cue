package golaberto

import pronto "github.com/bonisoft3/pronto"

build: checks: "renderer": {
	priority: 2
	seeded:   false
	browser:  true
	database: true
	srcs:     ["tests/db.ts", "tests/deno.json", "tests/deno.lock", "tests/visual-ready.ts", "shell/**"]
	warm:     [{config: "tests/deno.json", lock: "tests/deno.lock", entrypoints: ["tests/visual-ready.ts"]}]
	// Worker health does not establish that the odds fixture has been computed.
	cmds: [
		"deno run --config tests/deno.json --lock tests/deno.lock --frozen --allow-env --allow-net --allow-read --allow-sys tests/visual-ready.ts",
		"\(pronto.#ScreenBattery.check); deno run \(pronto.#ScreenBattery.flags) --allow-all ($omnishell | path join test engine-confidence host-golaberto.ts) $env.APP_URL (($env.BAYT_LOCAL_WORK_DIR? | default $nu.temp-dir) | path join renderer-evidence)",
	]
	note: "checks visible presentation, local acquisition and renderer adoption against the running app"
}
