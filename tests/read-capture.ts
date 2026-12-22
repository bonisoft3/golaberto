import { suite } from "./battery.ts";
import { EventEmitter } from "node:events";
import { strict as assert } from "node:assert";
import { crudReads } from "./reads.ts";

const test = suite({ id: "read-capture", host: "omnishell" });

test("capture rejection stays owned until settled reports it", async () => {
	const page = new EventEmitter();
	const reads = crudReads(page as never);
	const failure = new Error("document closed");
	page.emit("response", {
		request: () => ({ resourceType: () => "document" }),
		ok: () => true,
		text: () => Promise.reject(failure),
	});
	await new Promise((resolve) => setTimeout(resolve, 0));
	await assert.rejects(
		reads.settled(),
		(error) => error instanceof AggregateError && error.errors[0] === failure,
	);
});
test("capture combines SSR and network read addresses", async () => {
	const page = new EventEmitter();
	const reads = crudReads(page as never);
	page.emit("request", { url: () => "https://localhost/crud/player?limit=41" });
	page.emit("response", {
		request: () => ({ resourceType: () => "document" }),
		ok: () => true,
		url: () => "https://localhost/team",
		text: async () =>
			'<script type="application/json" id="pronto-reads">{"/crud/team_rating_chart?team_id=eq.1":"[]"}</script>',
	});
	assert.deepEqual((await reads.settled()).map((x) => x.pathname), [
		"/crud/player",
		"/crud/team_rating_chart",
	]);
});
