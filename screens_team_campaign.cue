package golaberto

code: capabilities: hatches: "team-campaign-tooltip": {
	kind: "host-dom"
	src: "shell/hatches/team-campaign-tooltip.js"
	files: ["shell/hatches/team-campaign-tooltip.js"]
	note: "Pointer-following tooltip placement and dismissal use DOM geometry; match data and tooltip content stay in the declared read and pure renderer."
}
code: surface: screens: "equipe-campeonato": hatches: ["team-campaign-tooltip"]

code: surface: handlers: "team-chart-context": {
	ir: "handler-team-chart-context"
	of: "equipe-campeonato"
	src: "shell/handlers/team-chart-context.js"
	note: "Refresh chart scale and zone bands when the group changes."
}
