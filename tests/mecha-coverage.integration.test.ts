import { suite } from "./battery.ts";
const testCase = suite({ id: "mecha-coverage.integration", host: "pglite", origin: "generated" });

import { reportJson } from "@bonisoft3/mecha/packages/machine-test/history.ts";
import assert from "node:assert/strict";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { readRootWitnesses } from "@bonisoft3/mecha/packages/machine-test/app.ts";
import { checkSqlApp } from "@bonisoft3/mecha/packages/machine-test/check-sql.ts";

const EXPECTED: Record<string, { covered: number; gaps: string[] }> = {
	sofa_provider: {
		covered: 3,
		gaps: [
			'["paused","refused",0]',
			'["paused","resumed",0]',
			'["blocked","refused",0]',
			'["blocked","resumed",0]',
			'["blocked","after:block",0]',
			'["judged","refused",0]',
			'["judged","resumed",0]',
			'["judged","always",0]',
			'["judged","always",1]',
		],
	},
	sofa_resource: {
		covered: 43,
		gaps: [
			'["answered","hasten",0]',
			'["answered","fetched",0]',
			'["answered","failed",0]',
			'["answered","reopened",0]',
			'["answered","paired",0]',
			'["answered","stopped",0]',
			'["answered","always",1]',
			'["refused","hasten",0]',
			'["refused","fetched",0]',
			'["refused","failed",0]',
			'["refused","reopened",0]',
			'["refused","paired",0]',
			'["refused","stopped",0]',
			'["review","fetched",0]',
		],
	},
	// sofa_request has no seeded rows in migrations and invokes external acquisition jobs.
	SofaRequestMachine: {
		covered: 0,
		gaps: ['["acquiring","invoke:done",0]', '["acquiring","invoke:error",0]'],
	},
};

testCase("migrated PGlite proof verifies GolAberto reducers and row machines under SQL policies and timers", async (battery) => {
	const app = fileURLToPath(new URL("../", import.meta.url));
	const report = await checkSqlApp(
		app,
		fileURLToPath(import.meta.resolve("@bonisoft3/pronto/")),
		fileURLToPath(import.meta.resolve("@bonisoft3/omnishell/")),
		await readRootWitnesses(app),
	);
	const serialized = reportJson(report);
	const sqlReport = Deno.env.get("MECHA_SQL_REPORT");
	if (sqlReport) {
		const target = resolve(app, sqlReport);
		await Deno.mkdir(dirname(target), { recursive: true });
		await Deno.writeTextFile(target, serialized);
	}
	battery.evidence("generated machine histories", JSON.parse(serialized));
	assert.equal(report.reports.length, 2);
	assert.equal(report.rowReports.length, 1);
	for (const machine of [...report.reports, ...report.rowReports]) {
		assert.deepEqual(machine.errors, [], machine.machine);
		for (const root of machine.roots) assert.deepEqual(root.coverage.failures, [], machine.machine);
		assert.equal(machine.covered.length, EXPECTED[machine.machine].covered, machine.machine);
		assert.deepEqual(machine.gaps, EXPECTED[machine.machine].gaps, machine.machine);
	}
	assert.deepEqual(report.rowReports[0].unsupported, [
		'["acquiring","invoke:done",0]',
		'["acquiring","invoke:error",0]',
		"no seeded row to execute",
	]);
});
