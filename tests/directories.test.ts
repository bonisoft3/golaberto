import assert from "node:assert/strict";
import {
	mountApp,
	type Row,
} from "@bonisoft3/omnishell/test/screen-harness.ts";
import { suite } from "./battery.ts";

const test = suite({ id: "directories", host: "omnishell-dom" });

function mount(screen: string, tables: Record<string, Row[]>) {
	return mountApp({
		appDir: new URL("../", import.meta.url),
		screen,
		tables,
		params: {},
		seed: 42,
		epoch: "2026-11-10T12:00:00.000Z",
		mountUnits: false,
		mountHostDom: false,
	});
}

test("test-venues: part of a name narrows the stadiums and the referees", async () => {
	for (
		const [screen, table, filter, query, name, other] of [
			["estadios", "stadium", "stadiums", "pacaembu", "Pacaembu", "Morumbi"],
			[
				"arbitros",
				"referee",
				"referees",
				"abade",
				"Cléber Wellington Abade",
				"José Silva",
			],
		]
	) {
		const m = await mount(screen, {
			[table]: [name, other].map((name, i) => ({
				id: String(i),
				name,
				slug: String(i),
				city: "São Paulo",
				country: "Brasil",
				location: "SP",
				search_key: name.toLowerCase(),
			})),
		});
		try {
			await m.settle();
			assert.equal(m.all("tbody tr").length, 2);
			const input = m.one("#" + filter + "-q");
			m.set(input, "value", query);
			m.fire(input, "input");
			await m.settle();
			assert.deepEqual(m.texts("tbody tr td:first-child"), [name]);
			if (table === "referee") {
				assert.deepEqual(m.texts("tbody tr td:last-child"), ["SP"]);
			}
		} finally {
			await m.stop();
		}
	}
});

const championships = [
	["Brasil - Campeonato Brasileiro Feminino 2026", "national", "women"],
	["Brasil - Campeonato Brasileiro 2026", "national", "pro"],
	["América do Sul - Copa Libertadores 2026", "continental", "pro"],
	["Europa - Champions League 2026", "continental", "pro"],
	["Europa - Europa League 2026", "continental", "pro"],
].map(([full_name, region, category_id], i) => ({
	id: String(i),
	full_name,
	name: full_name,
	region_name: full_name.split(" - ")[0],
	slug: String(i),
	region,
	category_id,
	search_key: full_name.toLowerCase(),
	begins: "2026-01-01",
}));

function catalog() {
	return mount("campeonatos", {
		championship: championships,
		category: [{ id: "women", name: "Feminino" }, {
			id: "pro",
			name: "Profissional",
		}],
	});
}

test("test-catalog-search: part of a name narrows the catalogue", async () => {
	const m = await catalog();
	try {
		await m.settle();
		assert.equal(m.all("tbody tr").length, championships.length);
		m.set("#catalog-q", "value", "libertadores");
		m.fire("#catalog-q", "input");
		await m.settle();
		assert.deepEqual(m.texts("tbody tr td:first-child"), [
			"América do Sul - Copa Libertadores 2026",
		]);
		m.set("#catalog-q", "value", "");
		m.fire("#catalog-q", "input");
		await m.settle();
		m.choose("#catalog-region", "continental");
		await m.settle();
		assert.equal(m.all("tbody tr").length, 3);
	} finally {
		await m.stop();
	}
});

test("test-catalog-category: every championship shows its category", async () => {
	const m = await catalog();
	try {
		await m.settle();
		const byName = Object.fromEntries(
			m.all(".catalog-table tbody tr").map((tr) => {
				const cells = [...tr.querySelectorAll("td")].map((td) => (td.textContent ?? "").trim());
				return [cells[0], cells[2]];
			}),
		);
		assert.equal(byName["Brasil - Campeonato Brasileiro Feminino 2026"], "Feminino");
		assert.equal(byName["Brasil - Campeonato Brasileiro 2026"], "Profissional");
	} finally {
		await m.stop();
	}
});

test("test-catalog-no-match: a search that matches nothing says so", async () => {
	const m = await catalog();
	try {
		await m.settle();
		m.set("#catalog-q", "value", "xyzzy");
		m.fire("#catalog-q", "input");
		await m.settle();
		assert.match(
			m.texts(".catalog-table").join(""),
			/Nenhum campeonato com esse nome nesta esfera\./,
		);
	} finally {
		await m.stop();
	}
});

test("test-teams: part of a name narrows the teams", async () => {
	const m = await mount("equipes", {
		geography_country: [],
		geography_region: [],
		team: Array.from(
			{ length: 41 },
			(_, i) => ({ id: String(i), slug: String(i), logo_key: null }),
		),
		team_directory: Array.from({ length: 41 }, (_, i) => {
			const name = i === 40 ? "Athletico-PR" : "Clube " + i;
			return {
				id: String(i),
				name,
				search_key: name.toLowerCase(),
				team_type: "club",
				country_search_key: "brasil",
				region_id: "south",
				country_id: "br",
				city: "Curitiba",
				country: "Brasil",
				rating: 100 - i,
				rating_display: String(100 - i),
			};
		}),
	});
	try {
		await m.settle();
		assert.equal(m.all("tbody tr").length, 40);
		m.set("#teams-q", "value", "athletico");
		m.fire("#teams-q", "input");
		await m.settle();
		assert.deepEqual(m.texts("tbody tr td"), [
			"Athletico-PR",
			"60",
			"Curitiba",
			"Brasil",
		]);
	} finally {
		await m.stop();
	}
});
