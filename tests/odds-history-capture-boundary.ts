import { assertEquals, assertRejects } from "@std/assert";
import { BoundedRuntime } from "@mecha/compute/bounded-runtime.ts";

Deno.test("a failed second rating day exposes no publishable first-day output", async () => {
	const directory = await Deno.makeTempDir();
	try {
		let failSecond = true;
		const runtime = await BoundedRuntime.create({
			directory,
			databaseUrl: "",
			source:
				`export const reads=[]; export const queries={}; export const finish=()=>({});
        export async function plan(host, _seed, checkpoint) {
          if (checkpoint === null) {
            return {checkpoint:1,writes:{team_rating:[{id:"day-1",rating:42}]},done:false};
          }
          await host.wasm("probe", {day:2});
          return {checkpoint:2,writes:{team_rating:[{id:"day-2",rating:43}]},done:true};
        }`,
			version: "date-range-probe",
			spec: {
				name: "ratings",
				file: "fixture.js",
				steps: "fixture-steps.js",
				to: ["team_rating"],
				wasm: ["probe.wasm"],
			},
			reads: [],
			queries: {},
			runner: {
				async run() {
					if (failSecond) throw new Error("simulated rating failure on day 2");
					return [true];
				},
			},
		});
		const capture = await runtime.capture();
		await assertRejects(
			() => runtime.calculate(capture),
			Error,
			"simulated rating failure on day 2",
		);
		assertEquals(
			(await Array.fromAsync(Deno.readDir(directory))).map((file) => file.name),
			[`capture-${capture.id}.duckdb`],
		);
		failSecond = false;
		const finished = await runtime.calculate(capture);
		const visible = [];
		for await (const page of runtime.pages(finished, "team_rating")) {
			visible.push(...page);
		}
		assertEquals(visible, [{ id: "day-1", rating: 42 }, {
			id: "day-2",
			rating: 43,
		}]);
	} finally {
		await Deno.remove(directory, { recursive: true });
	}
});
