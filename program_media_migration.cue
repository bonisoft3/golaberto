@extern(embed)

package golaberto

import "strings"

_nativeMediaSql: string @embed(file="services/database/sql/041_native_media.sql", type=text)
_nativeMediaUpgrade: strings.Replace(strings.Replace(_nativeMediaSql, "BEGIN;\n", "", 1), "\nCOMMIT;\n", "\n", -1)
code: state: migrations: "041_native_media": {operations: [{sql: {up: _nativeMediaUpgrade, onComplete: true}}]}

_authored: "media-controls": {
	files: "tests/media-controls.ts"
	note:  "media images use only bounded object keys and the existing blob route"
}
