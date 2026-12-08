package golaberto

// Read-only renderer and visual sweeps run before mutating acceptance and Airlock suites; check-acceptance already runs every live: case.
build: hostIntegration: suites: ["replay", "check-renderer", "visual", "check-acceptance", "check-constraints"]
