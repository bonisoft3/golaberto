// A resumed match: the model sees an appearance's second interval as a second
// row of the same appearance.
import { assertEquals } from "@std/assert";
import { plan } from "../../duckstream/player_ratings.pure.js";

const inputs = (appearance: Record<string, unknown>) => ({
	teams: [{ id: "h" }, { id: "a" }],
	games: [{ id: "g", home_id: "h", away_id: "a", date: "2025-02-06 19:45:00", home_field: 0, home_aet: 0, moment: 1738871100000 }],
	players: [{ id: "p" }, { id: "q" }],
	goals: [],
	team_ratings: ["h", "a"].map((team_id) => ({ team_id, measure_date: "2025-01-01", offense: 1.3, defense: 1.2 })),
	cutoff: [{ since: "2021-02-06" }],
	appearances: [
		{ id: "x", game_id: "g", player_id: "p", team_id: "h", on: 0, red: false, position: "cm", ...appearance },
		{ id: "y", game_id: "g", player_id: "q", team_id: "a", on: 0, off: 90, red: false, position: "cm" },
	],
});

Deno.test("a resumed appearance sends both intervals and a red card only on the second", () => {
	const [job] = plan(inputs({ off: 16, additional_on: 69, additional_off: 90, red: true }));
	assertEquals(
		job.input.request.appearances.filter((a: { player_id: number }) => a.player_id === 1)
			.map(({ on, off, red }: { on: number; off: number; red: boolean }) => [on, off, red]),
		[[0, 16, false], [69, 90, true]],
	);
});
