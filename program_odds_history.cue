@extern(embed)
package golaberto

import (
	"strings"
)

code: state: entities: {
 OddsHistoryInput: {
  id: "0x93286ce3da43cca3"
  table: "odds_history_input", durability: "server", access: scope: "internal"
  fields: [
   {ordinal: 1, name: "id", type: "string", pk: true},
   {ordinal: 2, name: "group_id", type: "uuid"},
   {ordinal: 3, name: "day", type: "date"},
   {ordinal: 4, name: "revision", type: "int64"},
   {ordinal: 5, name: "captured_at", type: "timestamp"},
   {ordinal: 6, name: "payload", type: "string"},
  ]
 }

	RatingRequest: {
		id: "0xe8d917a5ab59495b"
		table: "rating_request"
		durability: "server"
		access: scope: "internal"
		fields: [
			{ordinal: 1, name: "id", type: "uuid", pk: true},
			{ordinal: 2, name: "revision", type: "string"},
		]
	}
	RatingPublication: {
		id: "0xa55276ace7bf47c8"
		table: "rating_publication"
		durability: "live"
		access: scope: "internal"
		fields: [
			{ordinal: 1, name: "id", type: "uuid", pk: true},
			{ordinal: 2, name: "revision", type: "string"},
		]
	}
	OddsHistoryResult: {
		id: "0x9894172708eb710a"
		table: "odds_history_result"
		durability: "live"
		access: scope: "internal"
		fields: [
			{ordinal: 1, name: "id", type: "string", pk: true},
			{ordinal: 2, name: "group_id", type: "uuid"},
			{ordinal: 3, name: "team_id", type: "uuid"},
			{ordinal: 4, name: "recorded_on", type: "date"},
			{ordinal: 5, name: "captured_at", type: "timestamp"},
			{ordinal: 6, name: "position", type: "int32", cel: "this >= 1"},
			{ordinal: 7, name: "percent", type: "double", cel: "this >= 0 && this <= 100"},
			{ordinal: 8, name: "impossible", type: "bool", default: "false"},
		]
	}
}

_oddsHistorySql: string @embed(file="services/database/sql/063_odds_history.sql", type=text)
_matchProbabilityDailyCutoffSql: string @embed(file="services/database/sql/065_match_probability_daily_cutoff.sql", type=text)
_oddsHistoryFixtureSql: string @embed(file="services/database/sql/066_odds_history_fixture_invalidation.sql", type=text)
_oddsHistoryChartSql: string @embed(file="services/database/sql/064_odds_history_chart_cutoff.sql", type=text)
code: state: migrations: "20261203_z2_odds_history": operations: [{sql: {
	up: strings.Replace(strings.Replace(_oddsHistorySql, "BEGIN;\n", "", 1), "COMMIT;\n", "", -1) + "\n" + _oddsHistoryChartSql + "\n" + _matchProbabilityDailyCutoffSql + "\n" + _oddsHistoryFixtureSql
	onComplete: true
}}]
code: state: drains: "odds-history-day": {on: ["day_tick"], call: "refresh_odds_history"}
code: state: duckstreams: "odds-history": {
 name: "odds-history"
 ir: "odds-history"
 src: "computations/odds_history.js"
 risingwave: "duckstream/odds_history.risingwave.json"
 backend: "compute"
 steps: "duckstream/bounded-odds-history.ts"
 endowments: ["TextEncoder"]
 sources: football: {entities: ["OddsHistoryInput"], read: "snapshot"}
 wasm: ["computations/golaberto-odds.wasm"]
 onComplete: "complete_odds_history"
 sinks: results: {entity: "OddsHistoryResult", write: "upsert", version: "latest", transaction: "odds-history"}
}
code: state: duckstreams: "team-ratings": {
 sinks: publication: {entity: "RatingPublication", write: "upsert", version: "latest", transaction: "team-ratings"}
 onComplete: "refresh_odds_history"
}
