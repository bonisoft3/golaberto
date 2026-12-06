@extern(embed)
package golaberto

_teamFixtureDay: string @embed(file="services/database/sql/070_team_fixture_day.sql", type=text)

code: state: baseline: arrived: TeamFixtureDay: "20261207"
code: state: migrations: "20261208_team_fixture_day_read": operations: [{sql: {up: _teamFixtureDay, onComplete: true}}]
code: state: entities: {
TeamFixtureDay: {
	id: "0xea5f47fecadb57ee"
	table:      "team_fixture_day"
	durability: "server"
	access: {scope: "public"}
	fields: [
		{ordinal: 1, name: "id", type: "string", pk: true},
		{ordinal: 2, name: "team_id", type: "uuid"},
		{ordinal: 3, name: "category", type: "string"},
		{ordinal: 4, name: "side", type: "string"},
		{ordinal: 5, name: "day", type: "date"},
		{ordinal: 6, name: "games_before", type: "int32"},
		{ordinal: 7, name: "games", type: "int32"},
	]
}
}
code: surface: handlers: "fixture-start": {ir: "handler-fixture-start", of: "equipe", src: "shell/handlers/fixture-start.js", note: "a team's unplayed fixtures open a week before the reader's own today, in the reader's zone"}
code: surface: endowments: "shell/handlers/fixture-start.js": ["Intl"]
