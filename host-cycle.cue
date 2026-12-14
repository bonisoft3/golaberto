package golaberto

// Read-only renderer and visual sweeps run before mutating acceptance and Airlock suites; check-acceptance already runs every live: case.
// The native proof runs last: it copies a database per case on the stack's
// own server, and no suite after it shares the server with that work.
build: hostIntegration: suites: ["replay", "check-renderer", "visual", "check-acceptance", "check-constraints", "check-mecha-native"]
