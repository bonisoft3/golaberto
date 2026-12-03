@extern(embed)
package golaberto

_zoneChanceOutside: string @embed(file="services/database/sql/067_zone_chance_outside.sql", type=text)
code: state: migrations: "20261204_zone_chance_outside": operations: [{sql: {up: _zoneChanceOutside, onComplete: true}}]

_clinchedZoneHistory: string @embed(file="services/database/sql/068_clinched_zone_history.sql", type=text)
code: state: migrations: "20261205_clinched_zone_history": operations: [{sql: {up: _clinchedZoneHistory, onComplete: true}}]
