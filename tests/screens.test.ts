import assert from "node:assert/strict";
import {
	appCollections,
	appSeed,
	mountApp,
	type Mounted,
	type MountSpec,
	type Row,
} from "@bonisoft3/omnishell/test/screen-harness.ts";
import { suite } from "./battery.ts";

const test = suite({ id: "screens", host: "omnishell-dom", origin: "authored" });
const appDir = new URL("../", import.meta.url);
const collections = await appCollections(appDir);
const seed = await appSeed(appDir);

const REFUSED =
	"Não foi possível salvar: só editores alteram jogos, um jogo realizado tem o placar dos dois lados, e um gol precisa de um jogador da escalação. O que você editou continua aqui.";

const id = (n: number) => `00000000-0000-4000-8000-${String(n).padStart(12, "0")}`;

function mount(
	screen: string,
	tables: Record<string, Row[]>,
	opts: {
		params?: Record<string, string>;
		locale?: string;
		timeZone?: string;
		expectRefusal?: boolean;
		cluster?: MountSpec["cluster"];
	} = {},
): Promise<Mounted> {
	const base = Object.fromEntries(
		collections.map((name) => [name, (seed[name] ?? []).map((row) => ({ ...row }))]),
	);
	return mountApp({
		appDir,
		screen,
		tables: { ...base, ...tables },
		params: opts.params ?? {},
		locale: opts.locale,
		timeZone: opts.timeZone,
		expectRefusal: opts.expectRefusal,
		cluster: opts.cluster,
		seed: 42,
		epoch: "2026-11-10T12:00:00.000Z",
		mountUnits: false,
		mountHostDom: false,
	});
}

function valueOf(m: Mounted, selector: string): string {
	return (m.one(selector) as unknown as { value: string }).value;
}

const sortable = (when: string) => when.replace(/^(\d\d)\/(\d\d)\/(\d{4})\s*/, "$3$2$1 ");

function assertNewestFirst(days: string[]) {
	const keys = days.map(sortable);
	assert.ok(
		keys.length > 1 && keys.every((d, i) => i === 0 || keys[i - 1] >= d),
		`expected newest-first days, got: ${days.join(" | ")}`,
	);
}

function assertGroupedMatchList(m: Mounted, selector: string, upcoming: boolean) {
	const items = m.all(`${selector} > li`);
	assert.ok(items.length > 1);
	const groups = items.map((item) => {
		const dayEl = item.querySelectorAll(".day")[0];
		const hourEl = item.querySelectorAll(".hour")[0];
		const dayHeading = item.querySelectorAll(".game-day")[0];
		const compHeading = item.querySelectorAll(".game-group")[0];
		return {
			day: (dayEl?.textContent ?? "").trim(),
			hour: (hourEl?.textContent ?? "").trim(),
			championship: item.getAttribute("data-championship") ?? "",
			newDay: dayHeading?.getAttribute("data-new-day") === "true",
			newGroup: compHeading?.getAttribute("data-new-group") === "true",
			championshipHref: compHeading?.querySelectorAll("a")[0]?.getAttribute("href") ?? "",
			repeatedWhere: item.querySelectorAll(".game-row .where").length,
		};
	});
	const seen = new Set<string>();
	groups.forEach((group, i) => {
		const isNewDay = i === 0 || group.day !== groups[i - 1].day;
		assert.equal(group.newDay, isNewDay);
		assert.equal(group.newGroup, isNewDay || group.championship !== groups[i - 1].championship);
		const key = `${group.day}:${group.championship}`;
		if (group.newGroup) {
			assert.ok(!seen.has(key), `repeated championship heading: ${key}`);
			seen.add(key);
		} else {
			const prev = groups[i - 1].hour;
			assert.ok(upcoming ? prev <= group.hour : prev === "" || (group.hour !== "" && prev >= group.hour));
		}
		assert.ok(group.championshipHref);
		assert.equal(group.repeatedWhere, 0);
	});
}

test("gone screens show their missing-record messages when no row matches", async () => {
	const missing: [string, string][] = [
		["campeonato", "Este campeonato não existe ou foi removido."],
		["jogo", "Este jogo não existe ou foi removido."],
		["equipe", "Esta equipe não existe ou foi removida."],
		["jogador", "Este jogador não existe ou foi removido."],
		["estadio", "Este estádio não existe ou foi removido."],
		["arbitro", "Este árbitro não existe ou foi removido."],
	];
	for (const [screen, message] of missing) {
		const m = await mount(screen, {}, { params: { slug: "missing" }, locale: "pt-BR" });
		try {
			await m.settle();
			assert.ok((m.mount.textContent ?? "").includes(message), `${screen} missing "${message}"`);
		} finally {
			await m.stop();
		}
	}
});

test("test-championship-structure & test-standings-page: championship shows phase, 20-row table, and zone ranges", async () => {
	const champId = id(1);
	const phaseId = id(2);
	const groupId = id(3);
	const teams = Array.from({ length: 20 }, (_, i) => ({
		id: id(100 + i),
		slug: `team-${i + 1}`,
		name: i === 0 ? "Flamengo-RJ" : `Clube ${i + 1}`,
		logo_key: null,
	}));
	const standings = teams.map((team, i) => ({
		id: id(200 + i),
		group_id: groupId,
		team_id: team.id,
		team_name: team.name,
		position: i + 1,
		points: 60 - i * 2,
		played: 38,
		wins: 18,
		draws: 6,
		losses: 14,
		goals_for: 50,
		goals_against: 30,
		goal_diff: 20,
		zone: i === 0 ? "champion" : i < 4 ? "libertadores" : i === 4 ? "pre" : i < 11 ? "sulamericana" : i >= 16 ? "relegated" : null,
		form1: "w",
		form2: "d",
		form3: "w",
		form4: "l",
		form5: "w",
	}));
	const zones = [
		{ id: id(301), group_id: groupId, first: 1, last: 1, name: "Campeão", color: "#d4af37" },
		{ id: id(302), group_id: groupId, first: 1, last: 4, name: "Libertadores", color: "#2e7d32" },
		{ id: id(303), group_id: groupId, first: 5, last: 5, name: "Pré-Libertadores", color: "#1565c0" },
		{ id: id(304), group_id: groupId, first: 6, last: 11, name: "Sul-Americana", color: "#6a1b9a" },
		{ id: id(305), group_id: groupId, first: 17, last: 20, name: "Rebaixados", color: "#c62828" },
	];
	const m = await mount("campeonato", {
		championship: [{
			id: champId,
			slug: "brasileiro-2026",
			region_name: "Brasil",
			full_name: "Brasil - Campeonato Brasileiro 2026",
		}],
		phase: [{ id: phaseId, championship_id: champId, name: "Turno e Returno", position: 1 }],
		stage_group: [{ id: groupId, phase_id: phaseId, slug: "serie-a", name: "Série A", position: 1 }],
		team: teams,
		standing: standings,
		zone: zones,
	}, { params: { slug: "brasileiro-2026" }, locale: "pt-BR" });
	try {
		await m.settle();
		assert.deepEqual(m.texts(".championship h1"), ["Brasil - Campeonato Brasileiro 2026"]);
		assert.deepEqual(m.texts(".phase h2"), ["Turno e Returno"]);
		assert.equal(m.all(".standings tbody tr").length, 20);
		assert.equal(m.all(".zones li").length, 5);
		assert.equal(m.all(".championship .facts, .championship .points").length, 0);
		const first = m.all(".standings tbody tr")[0];
		assert.deepEqual([
			(first.querySelectorAll(".pos")[0].textContent ?? "").trim(),
			(first.querySelectorAll(".name .team-name")[0].textContent ?? "").trim(),
			(first.querySelectorAll(".pts")[0].textContent ?? "").trim(),
			first.getAttribute("data-zone") ?? "",
		], ["1", "Flamengo-RJ", "60", "champion"]);
		assert.deepEqual(m.texts(".zones .range"), ["1", "1–4", "5", "6–11", "17–20"]);
	} finally {
		await m.stop();
	}
});

test("test-championship-no-groups: phases with no groups announce the empty state", async () => {
	const champId = id(10);
	const m = await mount("campeonato", {
		championship: [{
			id: champId,
			slug: "libertadores-2026",
			region_name: "América do Sul",
			full_name: "América do Sul - Copa Libertadores 2026",
		}],
		phase: [
			{ id: id(11), championship_id: champId, name: "Oitavas de Final", position: 2 },
			{ id: id(12), championship_id: champId, name: "Fase de Grupos", position: 1 },
		],
		stage_group: [],
	}, { params: { slug: "libertadores-2026" }, locale: "pt-BR" });
	try {
		await m.settle();
		const expected = ["Oitavas de Final", "Fase de Grupos"];
		assert.deepEqual(m.texts(".phase h2"), expected);
		assert.deepEqual(m.texts(".local-stages .local-links a"), expected);
		assert.ok(m.texts(".phase").every((p) => p.includes("Esta fase ainda não tem grupos cadastrados.")));
	} finally {
		await m.stop();
	}
});

test("test-games-upcoming & test-games-results: tabs, day/competition grouping, ordering, and persisted tab", async () => {
	const rows: Row[] = [
		{
			id: id(201),
			slug: "up-1",
			championship_id: id(1),
			championship_slug: "br-a",
			championship_name: "Brasil - Série A",
			show_country: false,
			home_id: id(11),
			away_id: id(12),
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			home_country: "Brasil",
			away_country: "Brasil",
			home_logo_key: null,
			away_logo_key: null,
			played: false,
			fixture_available: true,
			day: "2026-11-12",
			kickoff: "2026-11-12T19:00:00Z",
			home_score: null,
			away_score: null,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
		},
		{
			id: id(202),
			slug: "up-2",
			championship_id: id(1),
			championship_slug: "br-a",
			championship_name: "Brasil - Série A",
			show_country: false,
			home_id: id(13),
			away_id: id(14),
			home_name: "Coritiba-PR",
			away_name: "Goiás-GO",
			home_country: "Brasil",
			away_country: "Brasil",
			home_logo_key: null,
			away_logo_key: null,
			played: false,
			fixture_available: true,
			day: "2026-11-12",
			kickoff: "2026-11-12T21:30:00Z",
			home_score: null,
			away_score: null,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
		},
		{
			id: id(203),
			slug: "up-3",
			championship_id: id(2),
			championship_slug: "br-b",
			championship_name: "Brasil - Série B",
			show_country: false,
			home_id: id(11),
			away_id: id(13),
			home_name: "Athletico-PR",
			away_name: "Coritiba-PR",
			home_country: "Brasil",
			away_country: "Brasil",
			home_logo_key: null,
			away_logo_key: null,
			played: false,
			fixture_available: true,
			day: "2026-11-13",
			kickoff: "2026-11-13T18:00:00Z",
			home_score: null,
			away_score: null,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
		},
		{
			id: id(204),
			slug: "res-1",
			championship_id: id(1),
			championship_slug: "br-a",
			championship_name: "Brasil - Série A",
			show_country: false,
			home_id: id(11),
			away_id: id(12),
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			home_country: "Brasil",
			away_country: "Brasil",
			home_logo_key: null,
			away_logo_key: null,
			played: true,
			fixture_available: true,
			day: "2026-11-09",
			kickoff: "2026-11-09T20:00:00Z",
			home_score: 2,
			away_score: 1,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
		},
		{
			id: id(205),
			slug: "res-2",
			championship_id: id(2),
			championship_slug: "br-b",
			championship_name: "Brasil - Série B",
			show_country: false,
			home_id: id(13),
			away_id: id(14),
			home_name: "Coritiba-PR",
			away_name: "Goiás-GO",
			home_country: "Brasil",
			away_country: "Brasil",
			home_logo_key: null,
			away_logo_key: null,
			played: true,
			fixture_available: true,
			day: "2026-11-08",
			kickoff: "2026-11-08T19:00:00Z",
			home_score: 0,
			away_score: 0,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
		},
	];
	let savedView: Row[] = [];
	const m = await mount("jogos", { game_archive: rows }, { locale: "pt-BR", timeZone: "America/Sao_Paulo" });
	try {
		await m.settle();
		assert.equal(m.one(".games-view").getAttribute("data-view"), "upcoming");
		const upcomingDays = m.texts(".games.upcoming .day").map(sortable);
		assert.ok(upcomingDays.length > 1 && upcomingDays.every((d, i) => i === 0 || upcomingDays[i - 1] <= d));
		assert.ok(m.texts(".games.upcoming .game-row .home")[0]);
		assert.ok(m.texts(".games.upcoming .game-row .away")[0]);
		assertGroupedMatchList(m, ".games.upcoming", true);

		m.fire("#games-tab-results", "click");
		await m.settle();
		assert.equal(m.one(".games-view").getAttribute("data-view"), "results");
		assert.equal(m.one("#games-tab-results").getAttribute("aria-selected"), "true");
		assert.ok(m.texts(".games.results .score b").every((s) => /^\d+$/.test(s)));
		assertNewestFirst(m.texts(".games.results .day"));
		assertGroupedMatchList(m, ".games.results", false);
		savedView = m.rows("games_view").map((r) => ({ ...r }));
	} finally {
		await m.stop();
	}

	const remounted = await mount(
		"jogos",
		{ game_archive: rows, games_view: savedView },
		{ locale: "pt-BR", timeZone: "America/Sao_Paulo" },
	);
	try {
		await remounted.settle();
		assert.equal(remounted.one(".games-view").getAttribute("data-view"), "results");
	} finally {
		await remounted.stop();
	}
});

function baseGameTables(gameId: string, opts: {
	played: boolean;
	homeScore?: number | null;
	awayScore?: number | null;
	homeAet?: number | null;
	awayAet?: number | null;
	homePen?: number | null;
	awayPen?: number | null;
	stadiumId?: string | null;
	refereeId?: string | null;
} = { played: true }) {
	const champId = id(10);
	const homeId = id(21);
	const awayId = id(22);
	const stadiumId = opts.stadiumId === undefined ? id(31) : opts.stadiumId;
	const refereeId = opts.refereeId === undefined ? id(41) : opts.refereeId;
	return {
		championship: [{ id: champId, slug: "brasileiro-2026", show_country: false }],
		team: [
			{ id: homeId, slug: "athletico-pr", name: "Athletico-PR", country: "Brasil", logo_key: null, stadium_id: stadiumId },
			{ id: awayId, slug: "bahia-ba", name: "Bahia-BA", country: "Brasil", logo_key: null, stadium_id: null },
		],
		stadium: stadiumId ? [{ id: stadiumId, slug: "pacaembu", name: "Pacaembu", city: "São Paulo", country: "Brasil", search_key: "pacaembu" }] : [],
		referee: refereeId ? [{ id: refereeId, slug: "abade", name: "Cléber Wellington Abade", location: "SP", search_key: "abade" }] : [],
		game: [{
			id: gameId,
			slug: gameId,
			played: opts.played,
			home_id: homeId,
			away_id: awayId,
			home_score: opts.homeScore ?? (opts.played ? 2 : null),
			away_score: opts.awayScore ?? (opts.played ? 1 : null),
			attendance: opts.played ? 25000 : null,
			stadium_id: stadiumId,
			referee_id: refereeId,
		}],
		game_card: [{
			id: gameId,
			championship_id: champId,
			championship_name: "Brasil - Campeonato Brasileiro 2026",
			phase_name: "Turno e Returno",
			home_id: homeId,
			away_id: awayId,
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			home_score: opts.homeScore ?? (opts.played ? 2 : null),
			away_score: opts.awayScore ?? (opts.played ? 1 : null),
			home_aet: opts.homeAet ?? null,
			away_aet: opts.awayAet ?? null,
			home_pen: opts.homePen ?? null,
			away_pen: opts.awayPen ?? null,
			played: opts.played,
			round: 28,
			day: "2026-09-20",
			kickoff: "2026-09-20T22:30:00Z",
			stadium_id: stadiumId,
			stadium_name: stadiumId ? "Pacaembu" : null,
			referee_id: refereeId,
			referee_name: refereeId ? "Cléber Wellington Abade" : null,
			attendance: opts.played ? 25000 : null,
		}],
		homeId,
		awayId,
	};
}

test("test-game-page & test-game-venue: game details, lineups, AET/shootout, venue links, and scenario controls render", async () => {
	const gameId = id(500);
	const setup = baseGameTables(gameId, { played: true });
	const players = Array.from({ length: 22 }, (_, i) => ({
		id: id(600 + i),
		slug: `player-${i + 1}`,
		name: i === 0 ? "F. Torres" : `Jogador ${i + 1}`,
		country: "Brasil",
	}));
	const lineups = players.map((player, i) => ({
		id: id(700 + i),
		game_id: gameId,
		player_id: player.id,
		player_slug: player.slug,
		player_name: player.name,
		side: i < 11 ? "home" : "away",
		position: i % 11 === 0 ? "GK" : "MF",
		bench: false,
		on_minute: 0,
		off_minute: 90,
		additional_on: null,
		additional_off: null,
		contribution: 0.4,
		yellow: i === 0,
		red: false,
	}));
	const goals = [
		{ id: id(801), game_id: gameId, player_id: players[0].id, side: "home", aet: false, minute: 12, penalty: false, own_goal: false },
		{ id: id(802), game_id: gameId, player_id: players[11].id, side: "away", aet: false, minute: 44, penalty: false, own_goal: false },
		{ id: id(803), game_id: gameId, player_id: players[1].id, side: "home", aet: false, minute: 78, penalty: false, own_goal: false },
	];
	const formRows = [
		{
			id: id(851),
			target_game_id: gameId,
			team_id: setup.homeId,
			game_slug: gameId,
			result: "w",
			day: "2026-09-10",
			kickoff: "2026-09-10T22:00:00Z",
			championship_name: "Brasil - Série A",
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			home_score: 1,
			away_score: 0,
		},
		{
			id: id(852),
			target_game_id: gameId,
			team_id: setup.awayId,
			game_slug: gameId,
			result: "l",
			day: "2026-09-11",
			kickoff: "2026-09-11T22:00:00Z",
			championship_name: "Brasil - Série A",
			home_name: "Bahia-BA",
			away_name: "Athletico-PR",
			home_score: 0,
			away_score: 2,
		},
	];
	const played = await mount("jogo", {
		championship: setup.championship,
		team: setup.team,
		stadium: setup.stadium,
		referee: setup.referee,
		game: setup.game,
		game_card: setup.game_card,
		player: players,
		match_lineup: lineups,
		goal: goals,
		match_recent_result: formRows,
		match_location: [{
			id: gameId,
			map_embed_url: null,
			home_latitude: null,
			home_longitude: null,
			away_latitude: null,
			away_longitude: null,
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			distance_km: null,
		}],
	}, { params: { slug: gameId }, locale: "pt-BR", timeZone: "America/Sao_Paulo" });
	try {
		await played.settle();
		assert.deepEqual(played.texts(".game h1.band"), ["Brasil - Campeonato Brasileiro 2026"]);
		assert.deepEqual(
			[...played.one(".scoreboard").querySelectorAll(":scope > *")].map((el) =>
				(el.textContent ?? "").replace(/\s+/g, ""),
			),
			["Athletico-PR", "2x1", "Bahia-BA"],
		);
		assert.deepEqual(played.texts(".game-facts dd").slice(0, 3), ["28", "20/09/2026", "19:30"]);
		assert.deepEqual(played.all(".goals li").map((el) => el.getAttribute("data-side")), ["home", "away", "home"]);
		assert.ok(played.all('.lineup[data-side="home"] tbody tr').length === 11);
		assert.ok(played.all('.lineup[data-side="away"] tbody tr').length === 11);
		assert.ok(played.all('.lineup tr[data-yellow="true"]').length > 0);
		assert.deepEqual(played.texts(".lineup caption"), ["Athletico-PR", "Bahia-BA"]);
		assert.equal(played.all(".match-context-form ol").length, 2);
		assert.equal(
			played.one(".match-context-location").querySelectorAll(".match-context-map-shell, .match-context-location-empty").length,
			1,
		);
		assert.deepEqual(played.texts(".extra .aet b"), ["", ""]);
		assert.deepEqual(played.texts(".extra .pen b"), ["", ""]);
		assert.deepEqual(played.texts('.game-facts dd > a'), ["Pacaembu", "Cléber Wellington Abade"]);
		assert.equal(played.one('.game-facts a[data-route="arbitro"]').getAttribute("href"), "/arbitro/abade");
	} finally {
		await played.stop();
	}

	// Unplayed match-probability scenario add/edit/remove controls
	const upcomingId = id(501);
	const upcomingSetup = baseGameTables(upcomingId, { played: false });
	const upcoming = await mount("jogo", {
		championship: upcomingSetup.championship,
		team: upcomingSetup.team,
		stadium: upcomingSetup.stadium,
		referee: upcomingSetup.referee,
		game: upcomingSetup.game,
		game_card: upcomingSetup.game_card,
		match_probability: [{
			id: upcomingId,
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			payload_json: JSON.stringify({
				rating_status: "available",
				timeline_status: "available",
				played: false,
				home_power: 1.6,
				away_power: 1.1,
				home_measure_date: "2026-09-19",
				away_measure_date: "2026-09-19",
				goals: [],
				red_cards: [],
			}),
		}],
	}, { params: { slug: upcomingId }, locale: "pt-BR", timeZone: "America/Sao_Paulo" });
	try {
		await upcoming.settle();
		assert.equal(upcoming.one('.game').getAttribute("data-played"), "false");
		assert.ok(upcoming.all('.match-probability-controls').length === 1);
		upcoming.fire("#match-probability-add-goal", "click");
		await upcoming.settle();
		const sideSelect = upcoming.one(".match-probability-event--goal select");
		const minInput = upcoming.one(".match-probability-event--goal input");
		upcoming.choose(sideSelect, "away");
		upcoming.fire(sideSelect, "input");
		upcoming.set(minInput, "value", "37");
		upcoming.fire(minInput, "input");
		await upcoming.settle();
		assert.equal(valueOf(upcoming, ".match-probability-event--goal select"), "away");
		assert.equal(valueOf(upcoming, ".match-probability-event--goal input"), "37");
		upcoming.fire("#match-probability-add-red-card", "click");
		await upcoming.settle();
		assert.equal(upcoming.all(".match-probability-event--red_card").length, 1);
		upcoming.fire(".match-probability-event--goal .match-probability-event__remove", "click");
		await upcoming.settle();
		assert.equal(upcoming.all(".match-probability-event").length, 1);
	} finally {
		await upcoming.stop();
	}

	// Extra time and penalty shootout display
	const aetId = id(502);
	const aetSetup = baseGameTables(aetId, { played: true, homeScore: 0, awayScore: 0, homeAet: 1, awayAet: 0 });
	const aet = await mount("jogo", {
		championship: aetSetup.championship,
		team: aetSetup.team,
		stadium: aetSetup.stadium,
		referee: aetSetup.referee,
		game: aetSetup.game,
		game_card: aetSetup.game_card,
		player: [players[0]],
		goal: [{ id: id(804), game_id: aetId, player_id: players[0].id, side: "home", aet: true, minute: 106, penalty: false, own_goal: false }],
	}, { params: { slug: aetId }, locale: "pt-BR" });
	try {
		await aet.settle();
		assert.deepEqual(aet.texts(".extra .aet"), ["Prorrogação 1–0"]);
		assert.deepEqual(aet.texts(".extra .pen b"), ["", ""]);
		assert.deepEqual(aet.texts(".goals .minute"), ["106"]);
		assert.deepEqual(aet.texts(".goals li a"), ["F. Torres"]);
	} finally {
		await aet.stop();
	}

	const penId = id(503);
	const penSetup = baseGameTables(penId, {
		played: true,
		homeScore: 0,
		awayScore: 0,
		homeAet: 0,
		awayAet: 0,
		homePen: 4,
		awayPen: 3,
	});
	const pen = await mount("jogo", {
		championship: penSetup.championship,
		team: penSetup.team,
		stadium: penSetup.stadium,
		referee: penSetup.referee,
		game: penSetup.game,
		game_card: penSetup.game_card,
	}, { params: { slug: penId }, locale: "pt-BR" });
	try {
		await pen.settle();
		assert.equal((pen.one(".extra").textContent ?? "").replace(/\s+/g, " ").trim(), "Prorrogação 0–0 Pênaltis 4–3");
	} finally {
		await pen.stop();
	}
});

test("test-venue-home, test-stadium-page & test-referee-page: grounds and referees list newest-first matches", async () => {
	const stadiumId = id(950);
	const refereeId = id(951);
	const teamId = id(952);
	const awayId = id(953);
	const champId = id(954);
	const gameCards: Row[] = [
		{
			id: id(960),
			championship_id: champId,
			championship_name: "Brasil - Série A",
			home_id: teamId,
			away_id: awayId,
			home_name: "São Paulo-SP",
			away_name: "Palmeiras-SP",
			home_score: 2,
			away_score: 0,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
			played: true,
			day: "2026-08-20",
			kickoff: "2026-08-20T20:00:00Z",
			stadium_id: stadiumId,
			referee_id: refereeId,
		},
		{
			id: id(961),
			championship_id: champId,
			championship_name: "Brasil - Série A",
			home_id: teamId,
			away_id: awayId,
			home_name: "São Paulo-SP",
			away_name: "Santos-SP",
			home_score: 1,
			away_score: 1,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
			played: true,
			day: "2026-08-10",
			kickoff: "2026-08-10T20:00:00Z",
			stadium_id: stadiumId,
			referee_id: refereeId,
		},
	];
	const sharedTables = {
		championship: [{ id: champId, slug: "br-a", show_country: false }],
		team: [
			{ id: teamId, slug: "sao-paulo", name: "São Paulo-SP", full_name: "São Paulo FC", city: "São Paulo", country: "Brasil", foundation_display: null, latitude: null, longitude: null, logo_key: null, stadium_id: stadiumId },
			{ id: awayId, slug: "palmeiras", name: "Palmeiras-SP", full_name: "SE Palmeiras", city: "São Paulo", country: "Brasil", foundation_display: null, latitude: null, longitude: null, logo_key: null, stadium_id: null },
		],
		stadium: [{ id: stadiumId, slug: "morumbis", name: "Morumbis", full_name: "Estádio do Morumbis", city: "São Paulo", country: "Brasil", search_key: "morumbis" }],
		referee: [{ id: refereeId, slug: "abade", name: "Cléber Wellington Abade", location: "SP", search_key: "abade" }],
		game: [
			{ id: id(960), slug: "sp-pal" },
			{ id: id(961), slug: "sp-san" },
		],
		game_card: gameCards,
	};

	const teamView = await mount("equipe", sharedTables, { params: { slug: "sao-paulo" }, locale: "pt-BR" });
	try {
		await teamView.settle();
		assert.deepEqual(teamView.texts('.game-facts dd[data-live="stadium"]'), ["Morumbis"]);
	} finally {
		await teamView.stop();
	}

	const stadiumView = await mount("estadio", sharedTables, { params: { slug: "morumbis" }, locale: "pt-BR" });
	try {
		await stadiumView.settle();
		assert.deepEqual(stadiumView.texts(".venue h1.band"), ["Morumbis"]);
		assert.ok(stadiumView.texts(".home-teams .chip").includes("São Paulo-SP"));
		assertNewestFirst(stadiumView.texts(".venue-games .day"));
	} finally {
		await stadiumView.stop();
	}

	const refereeView = await mount("arbitro", sharedTables, { params: { slug: "abade" }, locale: "pt-BR" });
	try {
		await refereeView.settle();
		assert.deepEqual(refereeView.texts(".venue .game-facts dd"), ["SP"]);
		assertNewestFirst(refereeView.texts(".venue-games .day"));
	} finally {
		await refereeView.stop();
	}
});

test("test-edit-link: edit button shows only when an editor grant is present", async () => {
	const gameId = id(510);
	const setup = baseGameTables(gameId);
	const granted = await mount("jogo", {
		championship: setup.championship,
		team: setup.team,
		stadium: setup.stadium,
		referee: setup.referee,
		game: setup.game,
		game_card: setup.game_card,
		editor: [{ id: id(1), app_user_id: id(2) }],
	}, { params: { slug: gameId }, locale: "pt-BR" });
	try {
		await granted.settle();
		assert.deepEqual(granted.texts(".edit-link"), ["Editar jogo"]);
	} finally {
		await granted.stop();
	}

	const plain = await mount("jogo", {
		championship: setup.championship,
		team: setup.team,
		stadium: setup.stadium,
		referee: setup.referee,
		game: setup.game,
		game_card: setup.game_card,
		editor: [],
	}, { params: { slug: gameId }, locale: "pt-BR" });
	try {
		await plain.settle();
		assert.equal(plain.all(".edit-link").length, 0);
	} finally {
		await plain.stop();
	}
});

test("test-edit-refused: refused game update and scorerless goal keep the edits in place", async () => {
	const gameId = id(520);
	const setup = baseGameTables(gameId);
	const m = await mount("editar", {
		championship: setup.championship,
		team: setup.team,
		stadium: setup.stadium,
		referee: setup.referee,
		game: setup.game,
		game_card: setup.game_card,
	}, { params: { slug: gameId }, locale: "pt-BR", expectRefusal: true });
	const attempted: { op: string; entity: string; row: Row }[] = [];
	m.store.patch = (entity, edits) => {
		attempted.push({ op: "update", entity, row: edits[0]?.changes ?? {} });
		return Promise.reject(new Error("forbidden"));
	};
	m.store.add = (entity, rows) => {
		attempted.push({ op: "create", entity, row: rows[0] ?? {} });
		return Promise.reject(new Error("missing scorer"));
	};
	try {
		await m.settle();
		m.set("#edit-home", "value", "7");
		m.fire("#edit-home", "input");
		await m.settle();
		m.fire("#edit-save", "click");
		await m.settle();
		assert.ok(attempted.some((c) => c.op === "update" && c.entity === "game" && c.row.home_score === 7));
		assert.equal(m.one(".edit").getAttribute("data-state"), "refused");
		assert.deepEqual(m.texts(".edit .refusal"), [REFUSED]);
		assert.equal(valueOf(m, "#edit-home"), "7");

		m.set("#goal-minute", "value", "77");
		m.fire("#goal-minute", "input");
		await m.settle();
		m.fire("#goal-add-away", "click");
		await m.settle();
		assert.ok(attempted.some((c) => c.op === "create" && c.entity === "goal" && c.row.minute === 77 && c.row.player_id === null));
		assert.equal(m.one(".edit").getAttribute("data-state"), "refused");
		assert.deepEqual(m.texts(".edit .refusal"), [REFUSED]);
		assert.equal(valueOf(m, "#goal-minute"), "77");
	} finally {
		await m.stop();
	}
});

test("test-comment-refused: refused comment keeps typed draft", async () => {
	const gameId = id(530);
	const setup = baseGameTables(gameId);
	const m = await mount("jogo", {
		championship: setup.championship,
		team: setup.team,
		stadium: setup.stadium,
		referee: setup.referee,
		game: setup.game,
		game_card: setup.game_card,
	}, {
		params: { slug: gameId },
		locale: "pt-BR",
		expectRefusal: true,
	});
	const attempted: { entity: string; row: Row }[] = [];
	m.store.add = (entity, rows) => {
		attempted.push({ entity, row: rows[0] ?? {} });
		return Promise.reject(new Error("forbidden"));
	};
	try {
		await m.settle();
		const composer = m.one(".composer");
		m.set("#comment-body", "value", "Golaço!");
		m.fire("#comment-body", "input");
		await m.settle();
		m.fire("#comment-post", "click");
		await m.settle();
		assert.ok(attempted.some((c) => c.entity === "comment" && c.row.body === "Golaço!"));
		assert.equal(composer.getAttribute("data-state"), "refused");
		assert.ok(m.texts(".composer .refusal")[0].length > 0);
		assert.equal(valueOf(m, "#comment-body"), "Golaço!");
	} finally {
		await m.stop();
	}
});

test("test-languages: headings, form labels, and archive date orders localize per locale", async () => {
	const es = await mount("campeonatos", {}, { locale: "es-AR" });
	try {
		await es.settle();
		assert.deepEqual(es.texts("h1.band"), ["Campeonatos"]);
		assert.deepEqual(es.texts('label[for="catalog-q"] > span'), ["Nombre"]);
	} finally {
		await es.stop();
	}

	const en = await mount("campeonatos", {}, { locale: "en-US" });
	try {
		await en.settle();
		assert.deepEqual(en.texts("h1.band"), ["Championships"]);
	} finally {
		await en.stop();
	}

	const gameId = id(540);
	const setup = baseGameTables(gameId);
	for (const [locale, dateText] of [["en-US", "09/20/2026"], ["pt-BR", "20/09/2026"]] as const) {
		const gameView = await mount("jogo", {
			championship: setup.championship,
			team: setup.team,
			stadium: setup.stadium,
			referee: setup.referee,
			game: setup.game,
			game_card: setup.game_card,
		}, { params: { slug: gameId }, locale, timeZone: "America/Sao_Paulo" });
		try {
			await gameView.settle();
			assert.deepEqual(gameView.texts(".game-facts dd").slice(1, 3), [dateText, "19:30"]);
		} finally {
			await gameView.stop();
		}

		const gamesView = await mount("jogos", {
			game_archive: [{
				id: gameId,
				slug: gameId,
				championship_id: id(10),
				championship_slug: "brasileiro-2026",
				championship_name: "Brasil - Campeonato Brasileiro 2026",
				show_country: false,
				home_id: setup.homeId,
				away_id: setup.awayId,
				home_name: "Athletico-PR",
				away_name: "Bahia-BA",
				home_country: "Brasil",
				away_country: "Brasil",
				home_logo_key: null,
				away_logo_key: null,
				played: false,
				fixture_available: true,
				day: "2026-09-20",
				kickoff: "2026-09-20T22:30:00Z",
				home_score: null,
				away_score: null,
				home_aet: null,
				away_aet: null,
				home_pen: null,
				away_pen: null,
			}],
		}, { locale, timeZone: "America/Sao_Paulo" });
		try {
			await gamesView.settle();
			assert.ok(gamesView.texts('.games.upcoming .game-day[data-new-day="true"]')[0].endsWith(", " + dateText));
			assert.equal(gamesView.texts(".games.upcoming .day")[0], dateText);
		} finally {
			await gamesView.stop();
		}
	}
});

function isoDate(dayOffset: number, base = Date.UTC(2026, 10, 10)): string {
	return new Date(base + dayOffset * 86_400_000).toISOString().slice(0, 10);
}

test("test-games-pagination: both match tabs page cleanly around seven-day cursor with bounded queries", async () => {
	const champId = id(1200);
	const upcoming: Row[] = Array.from({ length: 100 }, (_, i) => {
		const day = isoDate(i - 55 - 7);
		return {
			id: id(1300 + i),
			slug: `up-${i}`,
			championship_id: champId,
			championship_slug: "br-2026",
			championship_name: "Brasil - Série A",
			show_country: false,
			home_id: id(1201),
			away_id: id(1202),
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			home_country: "Brasil",
			away_country: "Brasil",
			home_logo_key: null,
			away_logo_key: null,
			played: false,
			fixture_available: true,
			day,
			kickoff: `${day}T20:00:00Z`,
			home_score: null,
			away_score: null,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
		};
	});
	const results: Row[] = Array.from({ length: 90 }, (_, i) => {
		const day = isoDate(-1 - i);
		return {
			id: id(1500 + i),
			slug: `res-${i}`,
			championship_id: champId,
			championship_slug: "br-2026",
			championship_name: "Brasil - Série A",
			show_country: false,
			home_id: id(1201),
			away_id: id(1202),
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			home_country: "Brasil",
			away_country: "Brasil",
			home_logo_key: null,
			away_logo_key: null,
			played: true,
			fixture_available: true,
			day,
			kickoff: `${day}T20:00:00Z`,
			home_score: 1,
			away_score: 0,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
		};
	});
	const slugs = (m: Mounted, view: string) =>
		m.all(`.games.${view} .game-row`).map((a) => a.getAttribute("data-param-slug") ?? "");
	const m = await mount("jogos", {
		matches_start: [{ id: "00000000-0000-0000-0000-000000000000", start_offset: 55, start_next_offset: 95, start_page: 3 }],
		game_archive: [...upcoming, ...results],
	}, { locale: "pt-BR", timeZone: "America/Sao_Paulo" });
	const observedArchiveFilters: string[] = [];
	const realQuery = m.store.query;
	m.store.query = (table, order, opts) => {
		if (table === "game_archive" && typeof opts?.filter === "string") {
			observedArchiveFilters.push(opts.filter);
		}
		return realQuery(table, order, opts);
	};
	try {
		await m.settle();
		assert.deepEqual(slugs(m, "upcoming"), upcoming.slice(55, 95).map((r) => String(r.slug)));
		assert.equal(m.one(".upcoming .archive-pager").getAttribute("data-page-offset"), "55");
		assert.ok(m.all(".upcoming .archive-pager [data-next-page]").length === 1);

		// Partial oldest page keeps the 15 rows before offset 15 without overlapping [15..55).
		m.fire("#matches-upcoming-previous", "click");
		await m.settle();
		assert.deepEqual(slugs(m, "upcoming"), upcoming.slice(15, 55).map((r) => String(r.slug)));
		m.fire("#matches-upcoming-previous", "click");
		await m.settle();
		assert.equal(m.one(".upcoming .archive-pager").getAttribute("data-page-offset"), "0");
		assert.deepEqual(slugs(m, "upcoming"), upcoming.slice(0, 15).map((r) => String(r.slug)));

		m.fire("#matches-upcoming-next", "click");
		await m.settle();
		assert.deepEqual(slugs(m, "upcoming"), upcoming.slice(15, 55).map((r) => String(r.slug)));
		m.fire("#matches-upcoming-next", "click");
		await m.settle();
		assert.deepEqual(slugs(m, "upcoming"), upcoming.slice(55, 95).map((r) => String(r.slug)));
		m.fire("#matches-upcoming-next", "click");
		await m.settle();
		assert.deepEqual(slugs(m, "upcoming"), upcoming.slice(95, 100).map((r) => String(r.slug)));
		assert.equal(m.all(".upcoming .archive-pager [data-next-page]").length, 0);

		// Switch to results, advance one page, then switch back to verify per-tab state retention.
		m.fire("#games-tab-results", "click");
		await m.settle();
		assert.deepEqual(slugs(m, "results"), results.slice(0, 40).map((r) => String(r.slug)));
		m.fire("#matches-results-next", "click");
		await m.settle();
		assert.deepEqual(slugs(m, "results"), results.slice(40, 80).map((r) => String(r.slug)));
		assert.ok(m.all(".results .archive-pager [data-next-page]").length === 1);

		m.fire("#games-tab-upcoming", "click");
		await m.settle();
		assert.deepEqual(slugs(m, "upcoming"), upcoming.slice(95, 100).map((r) => String(r.slug)));
		m.fire("#games-tab-results", "click");
		await m.settle();
		assert.deepEqual(slugs(m, "results"), results.slice(40, 80).map((r) => String(r.slug)));

		const chromeCss = await Deno.readTextFile(new URL("../shell/shared/chrome.css", import.meta.url));
		assert.ok(chromeCss.includes(".archive-pager:not(:has([data-next-page])) .page-next { display: none; }"));
		assert.ok(chromeCss.includes('.archive-pager[data-page-offset="0"] .page-previous { display: none; }'));
		assert.ok(observedArchiveFilters.some((f) => /\bplayed=is\.true\b/.test(f) && /\boffset=40\b/.test(f) && /\blimit=40\b/.test(f)));
		assert.ok(observedArchiveFilters.every((f) => {
			const match = /\blimit=(\d+)\b/.exec(f);
			return match !== null && Number(match[1]) >= 1 && Number(match[1]) <= 40;
		}));
	} finally {
		await m.stop();
	}
});

test("test-games-timezone: kickoff dates, times, grouping, and hourless matches follow reader timezone", async () => {
	const champId = id(1700);
	const homeId = id(1702);
	const awayId = id(1703);
	const gameId = id(1704);
	const hourlessId = id(1705);
	const prevId = id(1706);
	const crossDay = "2026-11-11T02:00:00Z";
	const mJogos = await mount("jogos", {
		matches_start: [{ id: "00000000-0000-0000-0000-000000000000", start_offset: 0, start_next_offset: 1, start_page: 1 }],
		game_archive: [
			{
				id: id(1710),
				slug: "tz-up",
				championship_id: champId,
				championship_slug: "tz",
				championship_name: "Brasil - Série A",
				show_country: false,
				home_id: homeId,
				away_id: awayId,
				home_name: "Athletico-PR",
				away_name: "Bahia-BA",
				home_country: "Brasil",
				away_country: "Brasil",
				home_logo_key: null,
				away_logo_key: null,
				played: false,
				fixture_available: true,
				day: "2026-11-11",
				kickoff: crossDay,
				home_score: null,
				away_score: null,
				home_aet: null,
				away_aet: null,
				home_pen: null,
				away_pen: null,
			},
			{
				id: id(1711),
				slug: "tz-res",
				championship_id: champId,
				championship_slug: "tz",
				championship_name: "Brasil - Série A",
				show_country: false,
				home_id: homeId,
				away_id: awayId,
				home_name: "Athletico-PR",
				away_name: "Bahia-BA",
				home_country: "Brasil",
				away_country: "Brasil",
				home_logo_key: null,
				away_logo_key: null,
				played: true,
				fixture_available: true,
				day: "2026-11-09",
				kickoff: "2026-11-09T23:00:00Z",
				home_score: 1,
				away_score: 0,
				home_aet: null,
				away_aet: null,
				home_pen: null,
				away_pen: null,
			},
		],
	}, { locale: "pt-BR", timeZone: "Asia/Tokyo" });
	try {
		await mJogos.settle();
		assert.deepEqual(mJogos.texts(".games.upcoming .day"), ["11/11/2026"]);
		assert.deepEqual(mJogos.texts(".games.upcoming .hour"), ["11:00"]);
		mJogos.fire("#games-tab-results", "click");
		await mJogos.settle();
		assert.deepEqual(mJogos.texts(".games.results .day"), ["10/11/2026"]);
		assert.deepEqual(mJogos.texts(".games.results .hour"), ["08:00"]);
	} finally {
		await mJogos.stop();
	}

	const mTokyoGame = await mount("jogo", {
		championship: [{ id: champId, slug: "tz-champ", show_country: false }],
		team: [
			{ id: homeId, slug: "tz-home", name: "Athletico-PR", country: "Brasil", logo_key: null, stadium_id: null },
			{ id: awayId, slug: "tz-away", name: "Bahia-BA", country: "Brasil", logo_key: null, stadium_id: null },
		],
		stadium: [],
		referee: [],
		game: [
			{ id: gameId, slug: "tz-timed", played: true, home_id: homeId, away_id: awayId, home_score: 2, away_score: 1, attendance: 1000, stadium_id: null, referee_id: null },
			{ id: hourlessId, slug: "tz-hourless", played: true, home_id: homeId, away_id: awayId, home_score: 0, away_score: 0, attendance: null, stadium_id: null, referee_id: null },
		],
		game_card: [
			{
				id: gameId,
				championship_id: champId,
				championship_name: "Brasil - Série A",
				phase_name: "Fase Única",
				home_id: homeId,
				away_id: awayId,
				home_name: "Athletico-PR",
				away_name: "Bahia-BA",
				home_score: 2,
				away_score: 1,
				home_aet: null,
				away_aet: null,
				home_pen: null,
				away_pen: null,
				played: true,
				round: 1,
				day: "2026-11-11",
				kickoff: crossDay,
				stadium_id: null,
				stadium_name: null,
				referee_id: null,
				referee_name: null,
				attendance: 1000,
			},
			{
				id: hourlessId,
				championship_id: champId,
				championship_name: "Brasil - Série A",
				phase_name: "Fase Única",
				home_id: homeId,
				away_id: awayId,
				home_name: "Athletico-PR",
				away_name: "Bahia-BA",
				home_score: 0,
				away_score: 0,
				home_aet: null,
				away_aet: null,
				home_pen: null,
				away_pen: null,
				played: true,
				round: 1,
				day: "2000-03-01",
				kickoff: null,
				stadium_id: null,
				stadium_name: null,
				referee_id: null,
				referee_name: null,
				attendance: null,
			},
		],
		match_recent_result: [{
			id: id(1712),
			target_game_id: gameId,
			team_id: homeId,
			game_slug: "tz-prev",
			result: "w",
			day: "2026-11-11",
			kickoff: crossDay,
			championship_name: "Brasil - Série A",
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			home_score: 1,
			away_score: 0,
		}],
		match_head_to_head: [{
			id: prevId,
			target_game_id: hourlessId,
			game_slug: "tz-prev-hourless",
			championship_name: "Brasil - Série A",
			day: "2000-03-01",
			kickoff: null,
			show_country: false,
			home_country: "Brasil",
			away_country: "Brasil",
			home_logo_key: null,
			away_logo_key: null,
			home_id: homeId,
			away_id: awayId,
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			home_score: 0,
			away_score: 0,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
		}],
	}, { params: { slug: "tz-timed" }, locale: "pt-BR", timeZone: "Asia/Tokyo" });
	try {
		await mTokyoGame.settle();
		assert.deepEqual(mTokyoGame.texts(".game-facts dd").slice(1, 3), ["11/11/2026", "11:00"]);
		const formLink = mTokyoGame.one(".match-context-form li a");
		assert.equal(formLink.getAttribute("title"), null);
		assert.equal(formLink.querySelectorAll('[data-text-format="date"]')[0].textContent?.trim(), "11/11/2026");
	} finally {
		await mTokyoGame.stop();
	}

	const mHourless = await mount("jogo", {
		championship: [{ id: champId, slug: "tz-champ", show_country: false }],
		team: [
			{ id: homeId, slug: "tz-home", name: "Athletico-PR", country: "Brasil", logo_key: null, stadium_id: null },
			{ id: awayId, slug: "tz-away", name: "Bahia-BA", country: "Brasil", logo_key: null, stadium_id: null },
		],
		stadium: [],
		referee: [],
		game: [{ id: hourlessId, slug: "tz-hourless", played: true, home_id: homeId, away_id: awayId, home_score: 0, away_score: 0, attendance: null, stadium_id: null, referee_id: null }],
		game_card: [{
			id: hourlessId,
			championship_id: champId,
			championship_name: "Brasil - Série A",
			phase_name: "Fase Única",
			home_id: homeId,
			away_id: awayId,
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			home_score: 0,
			away_score: 0,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
			played: true,
			round: 1,
			day: "2000-03-01",
			kickoff: null,
			stadium_id: null,
			stadium_name: null,
			referee_id: null,
			referee_name: null,
			attendance: null,
		}],
		match_head_to_head: [{
			id: prevId,
			target_game_id: hourlessId,
			game_slug: "tz-prev-hourless",
			championship_name: "Brasil - Série A",
			day: "2000-03-01",
			kickoff: null,
			show_country: false,
			home_country: "Brasil",
			away_country: "Brasil",
			home_logo_key: null,
			away_logo_key: null,
			home_id: homeId,
			away_id: awayId,
			home_name: "Athletico-PR",
			away_name: "Bahia-BA",
			home_score: 0,
			away_score: 0,
			home_aet: null,
			away_aet: null,
			home_pen: null,
			away_pen: null,
		}],
	}, { params: { slug: "tz-hourless" }, locale: "pt-BR", timeZone: "Asia/Tokyo" });
	try {
		await mHourless.settle();
		assert.deepEqual(mHourless.texts(".game-facts dd").slice(1, 3), ["01/03/2000", ""]);
		assert.deepEqual(mHourless.texts(".match-context-history .day"), ["01/03/2000"]);
		assert.deepEqual(mHourless.texts(".match-context-history .hour"), [""]);
	} finally {
		await mHourless.stop();
	}
});

test("test-team-page, test-team-rating & unplayed fixtures: team profile, rating, squad stats, and 7-day paginated windows", async () => {
	const teamId = id(1800);
	const oppId = id(1801);
	const champId = id(1802);
	const phaseId = id(1803);
	const groupId = id(1804);
	const catId = id(1805);
	const viverosId = id(1806);
	const otherPlayerId = id(1807);
	const games: Row[] = [];
	const teamGames: Row[] = [];
	for (let i = 0; i < 46; i++) {
		const day = i < 2 ? isoDate(-20 + i) : i < 4 ? isoDate(-7) : isoDate(-5 + i);
		const side = i % 2 === 0 ? "home" : "away";
		const categoryKey = i % 5 === 0 ? catId : "professional";
		const gid = id(1820 + i);
		const slug = `team-up-${i}`;
		games.push({ id: gid, slug });
		teamGames.push({
			id: id(1900 + i),
			game_id: gid,
			team_id: teamId,
			opponent_id: oppId,
			opponent_name: "Bahia-BA",
			championship_id: champId,
			championship_name: "Brasil - Série A",
			played: false,
			fixture_available: true,
			side,
			phase_key: phaseId,
			category_key: categoryKey,
			day,
			kickoff: `${day}T20:00:00Z`,
			goals_for: null,
			goals_against: null,
			result: null,
		});
	}
	const fixtureDays: Row[] = [];
	for (const cat of ["*", "professional", catId]) {
		for (const side of ["*", "home", "away"]) {
			const matching = teamGames.filter((g) =>
				(cat === "*" || g.category_key === cat) && (side === "*" || g.side === side)
			);
			const byDay = new Map<string, number>();
			for (const g of matching) byDay.set(String(g.day), (byDay.get(String(g.day)) ?? 0) + 1);
			let before = 0;
			for (const day of [...byDay.keys()].sort()) {
				const count = byDay.get(day)!;
				fixtureDays.push({ id: `${teamId}:${cat}:${side}:${day}`, team_id: teamId, category: cat, side, day, games_before: before, games: count });
				before += count;
			}
		}
	}
	const mTeam = await mount("equipe", {
		championship: [{ id: champId, slug: "brasileiro-2026", show_country: false }],
		category: [{ id: catId, name: "Sub-20" }],
		team: [
			{
				id: teamId,
				slug: "athletico-pr",
				name: "Athletico-PR",
				full_name: "Club Athletico Paranaense",
				city: "Curitiba",
				country: "Brasil",
				foundation_display: "26/03/1924",
				logo_key: null,
				stadium_id: null,
				latitude: null,
				longitude: null,
			},
			{ id: oppId, slug: "bahia-ba", name: "Bahia-BA", country: "Brasil", logo_key: null, stadium_id: null },
		],
		team_rating: [{ id: id(1808), team_id: teamId, measure_date: "2026-11-09", offense: 1.7, defense: 1.0, rating: 78.5 }],
		team_championship: [
			{ id: id(1809), team_id: teamId, championship_id: champId, championship_name: "Brasil - Campeonato Brasileiro 2026", status: "past", begins: "2026-03-01" },
		],
		player: [
			{ id: viverosId, slug: "k-viveros", name: "K. Viveros" },
			{ id: otherPlayerId, slug: "p-two", name: "P. Two" },
		],
		team_player_history: [
			{ id: id(1810), team_id: teamId, player_id: viverosId, player_name: "K. Viveros", position: "fw", country: "Colômbia", is_current: false, search_key: "k viveros" },
			{ id: id(1811), team_id: teamId, player_id: otherPlayerId, player_name: "P. Two", position: "mf", country: "Brasil", is_current: true, search_key: "p two" },
		],
		game: games,
		team_game: teamGames,
		team_fixture_day: fixtureDays,
	}, { params: { slug: "athletico-pr" }, locale: "pt-BR", timeZone: "Pacific/Kiritimati" });
	try {
		await mTeam.settle();
		assert.deepEqual(mTeam.texts(".team h1.band"), ["Athletico-PR"]);
		assert.deepEqual(mTeam.texts(".team .game-facts dd").slice(0, 4), ["Club Athletico Paranaense", "Curitiba", "Brasil", "26/03/1924"]);
		assert.equal(mTeam.texts(".rating abbr")[0], "78,5");
		assert.ok(mTeam.all(`.team-championship-list a[data-route="equipe-campeonato"][data-param-championship="brasileiro-2026"]`).length === 1);
		const playerSlugs = mTeam.all(".team-player-list a[data-route='jogador']").map((a) => a.getAttribute("data-param-slug"));
		assert.deepEqual([...playerSlugs].sort(), ["k-viveros", "p-two"]);
		assert.equal(new Set(playerSlugs).size, 2);

		const upcomingSlugs = () => mTeam.all("#team-fixtures-" + teamId + " .team-games .game-row").map((a) => a.getAttribute("data-param-slug") ?? "");
		const upcomingOffset = () => mTeam.one("#team-fixtures-" + teamId + " .archive-pager").getAttribute("data-page-offset");
		const expectUpcomingPage = (expected: string[], offset: number, end: number) => {
			assert.equal(upcomingOffset(), String(offset));
			assert.deepEqual(upcomingSlugs(), expected.slice(offset, end));
		};
		// Epoch 2026-11-10T12:00:00Z is 2026-11-11 in Pacific/Kiritimati (UTC+14), so 7 days prior is 2026-11-04.
		for (const [cat, side] of [["*", "*"], ["*", "home"], ["*", "away"], ["professional", "away"], [catId, "*"]] as const) {
			mTeam.choose("#team-upcoming-category", cat);
			mTeam.fire("#team-upcoming-category", "change");
			await mTeam.settle();
			mTeam.choose("#team-upcoming-side", side);
			mTeam.fire("#team-upcoming-side", "change");
			await mTeam.settle();
			const filteredRows = teamGames.filter((g) => (cat === "*" || g.category_key === cat) && (side === "*" || g.side === side));
			const expected = filteredRows.map((g) => `team-up-${games.findIndex((gm) => gm.id === g.game_id)}`);
			const start = filteredRows.filter((g) => String(g.day) < "2026-11-04").length;
			expectUpcomingPage(expected, start, start + 40);
			if (start > 0) {
				const prevOffset = Math.max(0, start - 40);
				mTeam.fire("#team-upcoming-previous", "click");
				await mTeam.settle();
				expectUpcomingPage(expected, prevOffset, start);
				mTeam.fire("#team-upcoming-next", "click");
				await mTeam.settle();
				expectUpcomingPage(expected, start, start + 40);
			}
			if (expected.length > start + 40) {
				mTeam.fire("#team-upcoming-next", "click");
				await mTeam.settle();
				expectUpcomingPage(expected, start + 40, start + 80);
				mTeam.fire("#team-upcoming-previous", "click");
				await mTeam.settle();
				expectUpcomingPage(expected, start, start + 40);
			}
		}
	} finally {
		await mTeam.stop();
	}

	const mSquad = await mount("equipe-campeonato", {
		championship: [{ id: champId, slug: "brasileiro-2026", show_country: false }],
		phase: [{ id: phaseId, championship_id: champId, name: "Série A", position: 1 }],
		stage_group: [{ id: groupId, phase_id: phaseId, slug: "serie-a-2026", name: "Grupo Único", position: 1 }],
		team: [{ id: teamId, slug: "athletico-pr", name: "Athletico-PR", logo_key: null }],
		team_championship: [{ id: id(1990), team_id: teamId, championship_id: champId, championship_name: "Brasil - Campeonato Brasileiro 2026", status: "past" }],
		team_group: [{ id: id(1991), team_id: teamId, group_id: groupId }],
		player: [{ id: viverosId, slug: "k-viveros", name: "K. Viveros" }],
		team_roster: [{
			id: id(1992),
			team_id: teamId,
			championship_id: champId,
			player_id: viverosId,
			player_name: "K. Viveros",
			search_key: "k viveros",
			position: "fw",
			played: 26,
			started: 26,
			came_on: 0,
			bench: 0,
			minutes: 2286,
			goals: 18,
			goals_per90: 0.709,
			contribution: 20,
			contribution_per90: 0.787,
			off_rating: 1,
			def_rating: 0,
			penalties: 4,
			own_goals: 0,
			yellow: 6,
			red: 0,
		}],
	}, { params: { slug: "athletico-pr", championship: "brasileiro-2026" }, locale: "pt-BR" });
	try {
		await mSquad.settle();
		const cells = mSquad.all(".team-roster .squad-table tbody tr:first-child td").map((td) => (td.textContent ?? "").trim());
		assert.deepEqual([0, 1, 2, 3, 4, 6, 7, 15, 16].map((c) => cells[c]), ["K. Viveros", "fw", "26", "26", "0", "2.286", "18", "6", "0"]);
	} finally {
		await mSquad.stop();
	}
});

test("test-standings-live: standing updates refresh championship table in place", async () => {
	const champId = id(2200);
	const phaseId = id(2201);
	const groupId = id(2202);
	const teamId = id(2203);
	const standingId = id(2204);
	const m = await mount("campeonato", {
		championship: [{ id: champId, slug: "brasileiro-2026", region_name: "Brasil", full_name: "Brasil - Campeonato Brasileiro 2026" }],
		phase: [{ id: phaseId, championship_id: champId, name: "Turno e Returno", position: 1 }],
		stage_group: [{ id: groupId, phase_id: phaseId, slug: "serie-a", name: "Série A", position: 1 }],
		team: [{ id: teamId, slug: "botafogo-rj", name: "Botafogo-RJ", logo_key: null }],
		standing: [{
			id: standingId,
			group_id: groupId,
			team_id: teamId,
			team_name: "Botafogo-RJ",
			position: 1,
			points: 40,
			played: 20,
			wins: 12,
			draws: 4,
			losses: 4,
			goals_for: 30,
			goals_against: 15,
			goal_diff: 15,
			zone: null,
			form1: "w",
			form2: "w",
			form3: "d",
			form4: "l",
			form5: "w",
		}],
		zone: [],
	}, { params: { slug: "brasileiro-2026" }, locale: "pt-BR" });
	try {
		await m.settle();
		assert.deepEqual(m.texts(".standings tbody tr .pts"), ["40"]);
		await m.store.update("standing", standingId, { points: 42 });
		await m.settle();
		assert.deepEqual(m.texts(".standings tbody tr .pts"), ["42"]);
	} finally {
		await m.stop();
	}
});

test("test-game-importance: unplayed fixture displays home and away importance", async () => {
	const gameId = id(2300);
	const setup = baseGameTables(gameId, { played: false });
	const m = await mount("jogo", {
		championship: setup.championship,
		team: setup.team,
		stadium: setup.stadium,
		referee: setup.referee,
		game: setup.game,
		game_card: setup.game_card,
		game_importance: [{ id: gameId, home: 12.5, away: 8.3 }],
	}, { params: { slug: gameId }, locale: "pt-BR" });
	try {
		await m.settle();
		assert.deepEqual(m.texts(".importance abbr span"), ["12,5", "8,3"]);
	} finally {
		await m.stop();
	}
});

test("test-chances-reach: zero-probability heat cells expose reachable vs impossible semantics", async () => {
	const champId = id(2400);
	const phaseId = id(2401);
	const groupId = id(2402);
	const teamId = id(2403);
	const zoneId = id(2404);
	const m = await mount("chances", {
		championship: [{ id: champId, slug: "brasileiro-2026", region_name: "Brasil", full_name: "Brasil - Campeonato Brasileiro 2026" }],
		phase: [{ id: phaseId, championship_id: champId, name: "Turno e Returno" }],
		stage_group: [{ id: groupId, phase_id: phaseId, slug: "serie-a-2026", name: "Série A" }],
		team: [{ id: teamId, slug: "flamengo-rj", name: "Flamengo-RJ", logo_key: null }],
		zone: [{ id: zoneId, group_id: groupId, name: "Campeão", color: "#d4af37", first: 1, last: 1 }],
		team_chance: [{ id: id(2405), group_id: groupId, team_id: teamId, team_name: "Flamengo-RJ", rank: 1, points: 70 }],
		zone_chance: [{ id: id(2406), group_id: groupId, team_id: teamId, zone_id: zoneId, color: "#d4af37", first: 1, last: 1, percent: 65, band: "high", reach: "", outside_percent: 0 }],
		position_chance: [
			{ id: id(2410), group_id: groupId, team_id: teamId, position: 1, percent: 65, band: "high", current: true, reach: "" },
			{ id: id(2411), group_id: groupId, team_id: teamId, position: 2, percent: 0, band: "zero", current: false, reach: "reachable" },
			{ id: id(2412), group_id: groupId, team_id: teamId, position: 3, percent: 0, band: "zero", current: false, reach: "impossible" },
		],
	}, { params: { slug: "serie-a-2026" }, locale: "pt-BR" });
	try {
		await m.settle();
		const cells = m.all(".heat .rows .heat-cell").map((el) => {
			const mark = el.querySelectorAll(".reach")[0];
			const wordsEl = el.querySelectorAll(".reach + .visually-hidden")[0];
			return {
				exact: (el.querySelectorAll(".exact")[0]?.textContent ?? "").trim(),
				reach: mark?.getAttribute("data-reach") ?? "",
				words: (wordsEl?.textContent ?? "").trim(),
			};
		});
		assert.deepEqual(cells, [
			{ exact: "65", reach: "", words: "" },
			{ exact: "0", reach: "reachable", words: "Ainda possível, raro demais para mostrar" },
			{ exact: "0", reach: "impossible", words: "Não pode mais acontecer" },
		]);
		const gamesCss = await Deno.readTextFile(new URL("../shell/shared/games.css", import.meta.url));
		assert.ok(gamesCss.includes('.reach[data-reach="reachable"]::after { content: "*"; }'));
	} finally {
		await m.stop();
	}
});
