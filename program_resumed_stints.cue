@extern(embed)
package golaberto

_resumedStints: string @embed(file="services/database/sql/069_resumed_stints.sql", type=text)
code: state: migrations: "20261206_resumed_stints": operations: [{sql: {up: _resumedStints, onComplete: true}}]
