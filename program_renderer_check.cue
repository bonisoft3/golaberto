package golaberto

import pronto "github.com/bonisoft3/pronto"

build: checks: "renderer": {
	priority: 2
	browser:  true
	database: true
	srcs:     ["shell/**"]
	warm:     [{config: "tests/deno.json", lock: "tests/deno.lock", entrypoints: ["tests/visual-ready.ts"]}]
	// Worker health does not establish that the odds fixture has been computed.
	cmds: [
		"deno run --config tests/deno.json --lock tests/deno.lock --frozen --allow-env --allow-net --allow-read --allow-sys tests/visual-ready.ts",
		"\(pronto.#Harness.check); deno run \(pronto.#Harness.flags) --allow-all ($omnishell | path join test engine-confidence host-golaberto.ts) $env.APP_URL (($env.BAYT_LOCAL_WORK_DIR? | default $nu.temp-dir) | path join renderer-evidence)",
	]
	note: "checks visible presentation, local acquisition and renderer adoption against the running app"
}
