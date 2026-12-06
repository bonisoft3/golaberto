@extern(embed)

package golaberto

_portableProjectionsSQL: string @embed(file="services/database/sql/050_portable_projections.sql", type=text)

code: state: {
	migrations: "050_portable_projections": operations: [{sql: {up: _portableProjectionsSQL, onComplete: true}}]
	migrations: "20261207_account_projection_lock": operations: [{sql: {
		up: """
			CREATE OR REPLACE TRIGGER team_projection_write_turn
			BEFORE UPDATE OR DELETE ON public.app_user
			FOR EACH STATEMENT EXECUTE FUNCTION public.take_team_projection_write_turn();
			"""
		onComplete: true
	}}]
	pipelines: {
		rounds: portableDrain: {on: ["game", "phase"], call: "refresh_phase_rounds"}
	}
}
