import { verification } from "@bonisoft3/pronto/verification-files.ts";
import { suite } from "./battery.ts";
const testCase = suite({ id: "mecha-coverage", host: "reducer", origin: "generated" });

import { parseReportJson, reportJson } from "@bonisoft3/mecha/packages/machine-test/history.ts";
import assert from "node:assert/strict";
import { resolve } from "node:path";
import { type AppReducer, coverAppReducer, type MachineCoverage, readRootWitnesses } from "@bonisoft3/mecha/packages/machine-test/app.ts";
import { replay } from "@bonisoft3/mecha/packages/machine-test/cases.ts";
import { ReducerSession } from "@bonisoft3/mecha/packages/machine-test/reducer-session.ts";
import { executeMecha } from "@bonisoft3/omnishell/test/mecha-local.ts";
import { fileURLToPath } from "node:url";

const EXPECTED: Record<string, { covered: number; gaps: string[] }> = {
	// Single-integer domain 0..999 excludes HTTP 401/403/429 witnesses; sofascore-schedule.ts covers paused/blocked/judged.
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
	// Transient answered/refused choice branches and review recovery are covered in sofascore-schedule.ts.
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
};

testCase("GolAberto reducers tour their declared charts and replay from initializers", async (battery) => {
	const app = fileURLToPath(new URL("../", import.meta.url));
	const source = Deno.env.get("MECHA_COVERAGE_SOURCE");
	let reports: MachineCoverage[];
	if (source) {
		reports = parseReportJson<{ reports: MachineCoverage[] }>(await Deno.readTextFile(resolve(app, source))).reports;
	} else {
		const reducers = await (await verification(app)).reducers<AppReducer>();
		const roots = await readRootWitnesses(app);
		reports = [];
		for (const name of Object.keys(reducers).sort()) {
			const { declaration: spec, compiled: artifact } = reducers[name];
			const execute = (input: unknown) => executeMecha(artifact.source, spec.fuel, input);
			const report = await coverAppReducer(spec, artifact, execute, { roots: roots[name] });
			reports.push(report);
			for (const { witness, coverage } of report.roots) {
				const root = await ReducerSession.initialize(spec, execute, witness.payload, { viewers: witness.seats });
				try {
					for (const test of coverage.cases) {
						const session = await root.fork();
						try {
							await replay(test, session, { machine: spec.name, code: artifact.engine.sha256 });
						} finally {
							await session.close();
						}
					}
				} finally {
					await root.close();
				}
			}
		}
	}
	assert.equal(reports.length, Object.keys(EXPECTED).length);
	for (const report of reports) {
		assert.deepEqual(report.errors, [], report.machine);
		for (const { coverage } of report.roots) assert.deepEqual(coverage.failures, [], report.machine);
		assert.deepEqual([...report.covered, ...report.gaps].sort(), [...report.declared].sort(), report.machine);
		if (!source || report.machine !== "sofa_resource") {
			assert(report.covered.length >= EXPECTED[report.machine].covered, report.machine);
			assert.deepEqual(report.gaps.filter(id => !EXPECTED[report.machine].gaps.includes(id)), [], report.machine);
		} else {
			assert(report.covered.length >= 36, report.machine);
		}
	}
	battery.evidence("generated machine histories", JSON.parse(reportJson({ version: 1, host: "reducer", reports })));
});
