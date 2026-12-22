// The machine rung of apps/golaberto: a pronto.#App compiled from ir.html
// (pinned below). Nobody reviews this; it must merely be checkable — cue vet,
// the ir bijection and the emitted surface are the contract.
@extern(embed)

package golaberto

import (
	pronto "github.com/bonisoft3/pronto"
	"list"
	"strings"
)

_matchesStartSql: string @embed(file="services/database/sql/048_matches_start.sql", type=text)
// What the edge ran as the request's own migration, and the machine since
// ([[../../plugins/pronto/docs/schema-change-admission#A new entity on a live database]]).
_sofaRequestApplied:    _      @embed(file="migrations/20261108_sofa_request.json")
_sofaTickApplied:       _      @embed(file="migrations/20261108_sofa_tick.json")
_substitutionApplied:   _      @embed(file="migrations/20261108_substitution.json")
_sofaRequestJobKeysSql: string @embed(file="migrations/20261113_sofa_request_job_keys.sql", type=text)
_sofaRequestOnceSql:    string @embed(file="migrations/20261113_sofa_request_once.sql", type=text)
_ruleArgumentEngines:   string @embed(file="migrations/20261114_rule_argument_engines.sql", type=text)
_signedInByAcr:         string @embed(file="migrations/20261116_signed_in_by_acr.sql", type=text)
_transitionEngines:     string @embed(file="migrations/20261120_transition_engines.sql", type=text)
// The sofa machines timed by XState's after; 063 and the engine carries keep
// the bytes a database ran.
_afterTimers: string @embed(file="migrations/20261121_after_timers.sql", type=text)
_engineSes:   string @embed(file="migrations/20261126_z_engine_ses.sql", type=text)
// The sofa engines over SES 2.3.0; 20261126_z_engine_ses keeps the bytes a
// database ran.
_sesEngines: string @embed(file="migrations/20261130_ses_engines.sql", type=text)
// The sofa engines that build their compartment once a connection;
// 20261130_ses_engines keeps the bytes a database ran.
_cachedEngines:             string @embed(file="migrations/20261209_cached_engines.sql", type=text)
_sofaRequestSeeds:          string @embed(file="migrations/20261121_sofa_request_seeds.sql", type=text)
_sofaRequestEndInvocation:  string @embed(file="migrations/20261218_sofa_request_end_invocation.sql", type=text)
_matchesStartUpgrade: strings.Replace(strings.Replace(_matchesStartSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_readParitySql:     string @embed(file="services/database/sql/035_read_parity.sql", type=text)
_readParityUpgrade: strings.Replace(strings.Replace(_readParitySql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

// 035 holds the text production's ledger has; the archive view's
// availability flag is 048's.
_archiveAvailabilitySql:     string @embed(file="services/database/sql/048_archive_availability.sql", type=text)
_archiveAvailabilityUpgrade: strings.Replace(strings.Replace(_archiveAvailabilitySql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_designMd:                 _      @embed(file="DESIGN.md", type=text)
_oddsCaptureSql:           string @embed(file="services/database/sql/034_idempotent_odds_capture.sql", type=text)
_catalogues:               _      @embed(glob="messages/*.json")
_homeGamesSql:             string @embed(file="services/database/sql/013_home_games.sql", type=text)
_homeGamesUpgrade:         strings.Replace(strings.Replace(_homeGamesSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)
_homeChampionshipsSql:     string @embed(file="services/database/sql/014_home_championships.sql", type=text)
_homeChampionshipsUpgrade: strings.Replace(strings.Replace(_homeChampionshipsSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_homePerformanceSql:     string @embed(file="services/database/sql/015_home_performance.sql", type=text)
_homePerformanceUpgrade: strings.Replace(strings.Replace(_homePerformanceSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_matchesPerformanceSql:     string @embed(file="services/database/sql/016_matches_performance.sql", type=text)
_matchesPerformanceUpgrade: strings.Replace(strings.Replace(_matchesPerformanceSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_gameCountriesSql:     string @embed(file="services/database/sql/017_game_countries.sql", type=text)
_gameCountriesUpgrade: strings.Replace(strings.Replace(_gameCountriesSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_normalizedGameFlagsSql:     string @embed(file="services/database/sql/019_normalized_game_flags.sql", type=text)
_normalizedGameFlagsUpgrade: strings.Replace(strings.Replace(_normalizedGameFlagsSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_homeReferenceSql:     string @embed(file="services/database/sql/020_home_reference_order.sql", type=text)
_homeReferenceUpgrade: strings.Replace(strings.Replace(_homeReferenceSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_recentChampionshipsSql:     string @embed(file="services/database/sql/022_recent_championships.sql", type=text)
_recentChampionshipsUpgrade: strings.Replace(strings.Replace(_recentChampionshipsSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_searchCollationSql:     string @embed(file="services/database/sql/023_search_collation.sql", type=text)
_searchCollationUpgrade: strings.Replace(strings.Replace(_searchCollationSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_teamDirectorySql:      string @embed(file="services/database/sql/024_team_directory.sql", type=text)
_teamDirectoryUpgrade:  strings.Replace(strings.Replace(_teamDirectorySql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)
_teamEnrichmentSql:     string @embed(file="services/database/sql/029_team_enrichment.sql", type=text)
_teamEnrichmentUpgrade: strings.Replace(strings.Replace(_teamEnrichmentSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_teamProfilesSql:     string @embed(file="services/database/sql/028_team_profiles.sql", type=text)
_teamProfilesUpgrade: strings.Replace(strings.Replace(_teamProfilesSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_campaignReadSql:     string @embed(file="services/database/sql/030_campaign_read.sql", type=text)
_campaignReadUpgrade: strings.Replace(strings.Replace(_campaignReadSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_archiveCompatibilitySql:     string @embed(file="services/database/sql/032_archive_compatibility.sql", type=text)
_archiveCompatibilityUpgrade: strings.Replace(strings.Replace(_archiveCompatibilitySql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_readableAddressesSql:     string @embed(file="services/database/sql/031_readable_addresses.sql", type=text)
_readableAddressesUpgrade: strings.Replace(strings.Replace(_readableAddressesSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

// SQLite tab queries and PostgreSQL stored keys share the same two mappings.
#SearchKey: {col: string, out: "replace(replace(replace(\(col), 'ı', 'i'), 'þ', 'th'), 'Þ', 'th')"}

_extendedSearchCollationSql:     string @embed(file="services/database/sql/025_search_letter_equivalences.sql", type=text)
_extendedSearchCollationUpgrade: strings.Replace(strings.Replace(_extendedSearchCollationSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_teamGeographySql:     string @embed(file="services/database/sql/026_team_geography.sql", type=text)
_teamGeographyUpgrade: strings.Replace(strings.Replace(_teamGeographySql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_teamTypeSql:     string @embed(file="services/database/sql/027_team_directory_type.sql", type=text)
_teamTypeUpgrade: strings.Replace(strings.Replace(_teamTypeSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_homeHighlightsSql:                string @embed(file="services/database/sql/021_home_highlights.sql", type=text)
_homeHighlightsUpgrade:            strings.Replace(strings.Replace(_homeHighlightsSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)
_homeGamesAtReadSql:               string @embed(file="services/database/sql/047_home_games_at_read.sql", type=text)
_homeGamesAtReadUpgrade:           strings.Replace(strings.Replace(_homeGamesAtReadSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)
_homeFeedRelationshipsSql:         string @embed(file="services/database/sql/050_home_feed_relationships.sql", type=text)
_homeFeedRelationshipsUpgrade:     strings.Replace(strings.Replace(_homeFeedRelationshipsSql, "BEGIN;\n", "", -1), "\nCOMMIT;\n", "\n", -1)
_homeFeedRelationshipNamesSql:     string @embed(file="services/database/sql/051_home_feed_relationship_names.sql", type=text)
_homeFeedRelationshipNamesUpgrade: strings.Replace(strings.Replace(_homeFeedRelationshipNamesSql, "BEGIN;\n", "", -1), "\nCOMMIT;\n", "\n", -1)

_routePerformanceSql:     string @embed(file="services/database/sql/018_route_performance.sql", type=text)
_routePerformanceUpgrade: strings.Replace(strings.Replace(_routePerformanceSql, "\nBEGIN;\n", "\n", -1), "\nCOMMIT;\n", "\n", -1)

_anonPublicSelectSql: """
	DO $$ DECLARE target text; rel char; BEGIN
	  FOREACH target IN ARRAY ARRAY[
	    'app_user','category','championship','championship_attendance','comment','community_access',
	    'game','game_archive','game_card','game_change','game_importance','geography_country',
	    'geography_region','goal','home_championship','home_feed','home_game_card',
	    'match_head_to_head','match_lineup','match_location','match_probability','match_recent_result',
	    'matches_game_card','matches_start','phase','phase_directory','phase_round','player',
	    'player_appearance','player_directory','player_directory_entry','player_game','player_rating',
	    'player_stat','position_chance','rating_eval','referee','stadium','stage_group','standing',
	    'team','team_campaign_point','team_championship','team_chance','team_comment','team_directory',
	    'team_game','team_group','team_latest_rating','team_odds_chart','team_odds_history',
	    'team_odds_progress','team_player','team_player_history','team_rating','team_rating_chart',
	    'team_roster','team_roster_total','user_activity','user_avatar','user_biography',
	    'user_directory','user_directory_entry','zone','zone_chance'
	  ] LOOP
	    SELECT c.relkind INTO rel FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
	      WHERE n.nspname = 'public' AND c.relname = target;
	    IF rel IN ('r', 'p') THEN
	      EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', target || '_anon_select', target);
	      EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT TO anon USING (true)', target || '_anon_select', target);
	    END IF;
	    IF rel IN ('r', 'p', 'v', 'm') THEN
	      EXECUTE format('GRANT SELECT ON public.%I TO anon', target);
	    END IF;
	  END LOOP;
	END $$;
	DO $$ BEGIN
	  IF to_regprocedure('public.game(public.team_campaign_point)') IS NOT NULL THEN
	    GRANT EXECUTE ON FUNCTION public.game(public.team_campaign_point) TO anon;
	  END IF;
	  IF to_regprocedure('public.team(public.team_campaign_point)') IS NOT NULL THEN
	    GRANT EXECUTE ON FUNCTION public.team(public.team_campaign_point) TO anon;
	  END IF;
	  IF to_regprocedure('public.compute_team_campaign_rows(uuid)') IS NOT NULL THEN
	    REVOKE EXECUTE ON FUNCTION public.compute_team_campaign_rows(uuid) FROM PUBLIC, anon;
	  END IF;
	END $$;
	REVOKE INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM anon;
	REVOKE INSERT, UPDATE, DELETE ON public.sofa_request, public.sofa_tick, public.substitution FROM anon;
	NOTIFY pgrst, 'reload schema';
	"""

// "2026" or "2026/2027", in immutable SQL: to_char is only STABLE.
_season: "extract(year from begins)::int::text || CASE WHEN extract(year from begins) = extract(year from ends) THEN '' ELSE '/' || extract(year from ends)::int::text END"

// dd/mm/yyyy from a DATE column, in immutable SQL: `date::text` reads DateStyle.
#dmy: {
	let D = self
	col: string
	out: "lpad(extract(day from \(D.col))::int::text, 2, '0') || '/' || lpad(extract(month from \(D.col))::int::text, 2, '0') || '/' || extract(year from \(D.col))::int::text"
}
_dmy: (#dmy & {col: "day"}).out
// HH:MM of the kickoff on Brasília's wall clock, as the archive prints it;
// AT TIME ZONE with a literal zone is immutable where to_char is not.
_hm: "CASE WHEN kickoff IS NULL THEN '' ELSE lpad(extract(hour from (kickoff AT TIME ZONE 'America/Sao_Paulo'))::int::text, 2, '0') || ':' || lpad(extract(minute from (kickoff AT TIME ZONE 'America/Sao_Paulo'))::int::text, 2, '0') END"

// A count of goals: nobody scores a hundred.
_score: "this >= 0 && this < 100"

code: pronto.#App & {
	state: entities: {
		// The auth plane's person: every reader is one, a guest until a passkey
		// keeps them (ir decision-guest-reading).
		AppUser: {
			id:         "0x8648317c916df7f6"
			table:      "app_user"
			durability: "server"
			// Public: a handle is a byline (ir decision-comments).
			access: {scope: "public"}
			fields: [
				// No default: the auth service supplies the id.
				{ordinal: 1, name: "id", type: "uuid", pk: true},
				{ordinal: 2, name: "handle", type: "string", unique: true, cel: "this.size() > 0"},
				{ordinal: 3, name: "created_at", type: "timestamp", default: "now()"},
			]
		}
		Category: {
			id:         "0xfb1a379e02ff00a5"
			table:      "category"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "name", type: "string", unique: true, cel: "this.size() > 0 && this.size() <= 40"},
			]
		}
		Championship: {
			id:         "0xc7dbf58fcb09211a"
			table:      "championship"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "name", type: "string", cel: "this.size() > 0 && this.size() <= 120"},
				// None is the professional class.
				{ordinal: 3, name: "category_id", type: "uuid", required: false, ref: "category"},
				{ordinal: 4, name: "region", type: "string", default: "'national'", cel: "this in ['world', 'continental', 'national']"},
				{ordinal: 5, name: "region_name", type: "string", cel: "this.size() > 0 && this.size() <= 60"},
				{ordinal: 6, name: "begins", type: "date"},
				{ordinal: 7, name: "ends", type: "date"},
				{ordinal: 8, name: "point_win", type: "int32", default: "3", cel: "this >= 0 && this <= 9"},
				{ordinal: 9, name: "point_draw", type: "int32", default: "1", cel: "this >= 0 && this <= 9"},
				{ordinal: 10, name: "point_loss", type: "int32", default: "0", cel: "this >= 0 && this <= 9"},
				{ordinal: 11, name: "show_country", type: "bool", default: "false"},
				{ordinal: 12, name: "season", type: "string", generated: _season},
				{ordinal: 13, name: "full_name", type: "string", generated: "region_name || ' - ' || name || ' ' || \(_season)"},
				// The championship table highlighted below the home game feeds.
				{ordinal: 14, name: "featured", type: "bool", default: "false"},
				{ordinal: 15, name: "search_name", type: "string", generated: "region_name || ' - ' || name || ' ' || \(_season)"},
				{ordinal: 16, name: "search_key", type: "string", generated: (#SearchKey & {col: "region_name || ' - ' || name || ' ' || \(_season)"}).out},
				{ordinal: 17, name: "slug", type: "string", unique: true, default: "''", cel: "this.matches('^[a-z0-9]+(-[a-z0-9]+)*$')"},
				{ordinal: 18, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 19, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
			]
			invariant: {cel: "this.ends >= this.begins"}
			indexes:   [{on: "begins"}]
		}
		HomeChampionship: {
			id:         "0x9f7e16021a981047"
			table:      "home_championship"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, ref: "championship"},
				{ordinal: 2, name: "region", type: "string"},
				{ordinal: 3, name: "region_name", type: "string"},
				{ordinal: 4, name: "full_name", type: "string"},
				{ordinal: 5, name: "strength", type: "double"},
			]
		}
		Phase: {
			id:         "0xb8d8d6dc02bc184b"
			table:      "phase"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "championship_id", type: "uuid", ref: "championship"},
				{ordinal: 3, name: "name", type: "string", cel: "this.size() > 0 && this.size() <= 60"},
				{ordinal: 4, name: "position", type: "int32", default: "0", cel: "this >= 0"},
				// The tie-break ladder, most significant first.
				{ordinal: 5, name: "sort", type: "string", default: "'pt,w,gd,gf,gp,g_away,name'", cel: "this.matches('^(pt|w|gd|gf|name|g_average|gp|g_aet|head|g_away|bias)(,(pt|w|gd|gf|name|g_average|gp|g_aet|head|g_away|bias))*$')"},
				{ordinal: 6, name: "bonus_points", type: "int32", default: "0", cel: "this >= 0 && this <= 9"},
				{ordinal: 7, name: "bonus_points_threshold", type: "int32", default: "0", cel: _score},
				{ordinal: 8, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 9, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
			]
			indexes: [{on: "championship_id"}]
		}
		Group: {
			id:         "0xf221e9f7e13f6121"
			table:      "stage_group"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "phase_id", type: "uuid", ref: "phase"},
				{ordinal: 3, name: "name", type: "string", cel: "this.size() > 0 && this.size() <= 40"},
				{ordinal: 4, name: "position", type: "int32", default: "0", cel: "this >= 0"},
				{ordinal: 5, name: "slug", type: "string", unique: true, default: "''", cel: "this.matches('^[a-z0-9]+(-[a-z0-9]+)*$')"},
				{ordinal: 6, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 7, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
			]
			indexes: [{on: "phase_id"}]
		}
		Zone: {
			id:         "0xdc19a20e3738e3ce"
			table:      "zone"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "group_id", type: "uuid", ref: "stage_group"},
				{ordinal: 3, name: "name", type: "string", cel: "this.size() > 0 && this.size() <= 120"},
				{ordinal: 4, name: "color", type: "string", cel: "this in ['champion', 'promotion', 'qualify', 'playoff', 'relegation'] || this.matches('^#[0-9a-fA-F]{6}$')"},
				{ordinal: 5, name: "first", type: "int32", cel: "this >= 1"},
				{ordinal: 6, name: "last", type: "int32", cel: "this >= 1"},
				{ordinal: 7, name: "positions", type: "string", default: "''", cel: "this == '' || (this.size() <= 4999 && this.matches('^[1-9][0-9]{0,3}(,[1-9][0-9]{0,3})*$'))"},
				{ordinal: 8, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 9, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
			]
			invariant: {cel: "this.last >= this.first"}
			indexes:   [{on: "group_id"}]
		}
		Stadium: {
			id:         "0x9f93bd78c79319bf"
			table:      "stadium"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "name", type: "string", cel: "this.size() > 0 && this.size() <= 80"},
				{ordinal: 3, name: "full_name", type: "string", required: false, cel: "this.size() <= 160"},
				{ordinal: 4, name: "city", type: "string", required: false, cel: "this.size() <= 80"},
				{ordinal: 5, name: "country", type: "string", required: false, cel: "this.size() <= 60"},
				{ordinal: 6, name: "search_name", type: "string", generated: "name"},
				{ordinal: 7, name: "search_key", type: "string", generated: (#SearchKey & {col: "name"}).out},
				{ordinal: 8, name: "slug", type: "string", unique: true, default: "''", cel: "this.matches('^[a-z0-9]+(-[a-z0-9]+)*$')"},
				{ordinal: 9, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 10, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
			]
		}
		Team: {
			id:         "0xb229052b7479a008"
			table:      "team"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "name", type: "string", cel: "this.size() > 0 && this.size() <= 60"},
				{ordinal: 3, name: "full_name", type: "string", required: false, cel: "this.size() <= 160"},
				{ordinal: 4, name: "city", type: "string", required: false, cel: "this.size() <= 80"},
				{ordinal: 5, name: "country", type: "string", cel: "this.size() > 0 && this.size() <= 60"},
				{ordinal: 6, name: "foundation", type: "date", required: false},
				{ordinal: 7, name: "stadium_id", type: "uuid", required: false, ref: "stadium"},
				{ordinal: 8, name: "team_type", type: "string", default: "'club'", cel: "this in ['club', 'national']"},
				{ordinal: 9, name: "foundation_display", type: "string", generated: (#dmy & {col: "foundation"}).out},
				{ordinal: 10, name: "search_name", type: "string", generated: "name"},
				{ordinal: 11, name: "search_key", type: "string", generated: (#SearchKey & {col: "name"}).out},
				{ordinal: 12, name: "latitude", type: "double", required: false, cel: "this >= -90 && this <= 90"},
				{ordinal: 13, name: "longitude", type: "double", required: false, cel: "this >= -180 && this <= 180"},
				{ordinal: 14, name: "slug", type: "string", unique: true, default: "''", cel: "this.matches('^[a-z0-9]+(-[a-z0-9]+)*$')"},
				{ordinal: 15, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 16, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 17, name: "logo_key", type: "string", required: false},
			]
			indexes: [{on: "name"}]
		}
		TeamChampionship: {
			id:         "0xfaf8931af57f6e66"
			table:      "team_championship"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 3, name: "championship_id", type: "uuid", ref: "championship"},
				{ordinal: 4, name: "championship_name", type: "string"},
				{ordinal: 5, name: "begins", type: "date"},
				{ordinal: 6, name: "ends", type: "date"},
				{ordinal: 7, name: "status", type: "string", cel: "this in ['current', 'upcoming', 'past']"},
			]
			indexes: [{on: "team_id"}]
		}
		TeamGroup: {
			id:         "0xa881d0753d2d99d0"
			table:      "team_group"
			durability: "server"
			access:     {scope: "public"}
			uniques:    [{name: "uq_team_group", cols: ["group_id", "team_id"]}]
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "group_id", type: "uuid", ref: "stage_group"},
				{ordinal: 3, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 4, name: "add_sub", type: "int32", default: "0", cel: "this >= -99 && this <= 99"},
				{ordinal: 5, name: "bias", type: "int32", default: "0", cel: "this >= -99 && this <= 99"},
				{ordinal: 6, name: "comment", type: "string", required: false, cel: "this.size() <= 1000"},
				{ordinal: 7, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 8, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
			]
			indexes: [{on: "team_id"}]
		}
		Referee: {
			id:         "0xeeeb9eb6d5806593"
			table:      "referee"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "name", type: "string", cel: "this.size() > 0 && this.size() <= 80"},
				{ordinal: 3, name: "location", type: "string", required: false, cel: "this.size() <= 80"},
				{ordinal: 4, name: "search_name", type: "string", generated: "name"},
				{ordinal: 5, name: "search_key", type: "string", generated: (#SearchKey & {col: "name"}).out},
				{ordinal: 6, name: "slug", type: "string", unique: true, default: "''", cel: "this.matches('^[a-z0-9]+(-[a-z0-9]+)*$')"},
				{ordinal: 7, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 8, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
			]
		}
		GeographyRegion: {
			id:         "0xbd185e5ceb027f7d"
			table:      "geography_region"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "name", type: "string"},
				{ordinal: 3, name: "message_key", type: "string"},
				{ordinal: 4, name: "search_key", type: "string"},
			]
		}
		GeographyCountry: {
			id:         "0xb37475df2e5b43d6"
			table:      "geography_country"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "name", type: "string"},
				{ordinal: 3, name: "region_id", type: "string"},
				{ordinal: 4, name: "message_key", type: "string"},
				{ordinal: 5, name: "aliases", type: "string"},
				{ordinal: 6, name: "search_key", type: "string"},
				{ordinal: 7, name: "region_search_key", type: "string"},
			]
		}
		TeamDirectory: {
			id:         "0x93d75c8ddada8190"
			table:      "team_directory"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, ref: "team"},
				{ordinal: 2, name: "name", type: "string"},
				{ordinal: 3, name: "city", type: "string", required: false},
				{ordinal: 4, name: "country", type: "string", required: false},
				{ordinal: 5, name: "rating", type: "double", required: false},
				{ordinal: 6, name: "measure_date", type: "date", required: false},
				{ordinal: 7, name: "search_name", type: "string", generated: "name"},
				{ordinal: 8, name: "search_country", type: "string", generated: "coalesce(country, '')"},
				{ordinal: 9, name: "rating_display", type: "string", generated: "CASE WHEN rating IS NULL THEN '—' ELSE round(rating::numeric, 2)::text END"},
				{ordinal: 10, name: "search_key", type: "string", generated: (#SearchKey & {col: "name"}).out},
				{ordinal: 11, name: "country_key", type: "string", generated: (#SearchKey & {col: "coalesce(country, '')"}).out},
				{ordinal: 12, name: "country_id", type: "string", default: "''"},
				{ordinal: 13, name: "region_id", type: "string", default: "''"},
				{ordinal: 14, name: "country_search_key", type: "string", default: "''"},
				{ordinal: 15, name: "region_search_key", type: "string", default: "''"},
				{ordinal: 16, name: "team_type", type: "string", default: "'club'", cel: "this in ['club', 'national']"},
			]
		}
		Player: {
			id:         "0xb159e5039a3133ce"
			table:      "player"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "name", type: "string", cel: "this.size() > 0 && this.size() <= 60"},
				{ordinal: 3, name: "full_name", type: "string", required: false, cel: "this.size() <= 160"},
				{ordinal: 4, name: "birth", type: "date", required: false},
				{ordinal: 5, name: "country", type: "string", required: false, cel: "this.size() <= 60"},
				{ordinal: 6, name: "height", type: "int32", required: false, cel: "this >= 100 && this <= 230"},
				{ordinal: 7, name: "position", type: "string", required: false, cel: "this in ['g', 'dr', 'dc', 'dl', 'dm', 'cm', 'am', 'fw']"},
				{ordinal: 8, name: "slug", type: "string", unique: true, default: "''", cel: "this.matches('^[a-z0-9]+(-[a-z0-9]+)*$')"},
				{ordinal: 9, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 10, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
			]
			indexes: [{on: "name"}]
		}
		TeamPlayer: {
			id:         "0xdbcdb9bb5c808317"
			table:      "team_player"
			durability: "server"
			access:     {scope: "public"}
			uniques:    [{name: "uq_team_player", cols: ["championship_id", "team_id", "player_id"]}]
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "championship_id", type: "uuid", ref: "championship"},
				{ordinal: 3, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 4, name: "player_id", type: "uuid", ref: "player"},
				{ordinal: 5, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 6, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
			]
			indexes: [{on: "player_id"}, {on: "team_id"}]
		}
		TeamRoster: {
			id:         "0xbf8641dc49e18232"
			table:      "team_roster"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 3, name: "championship_id", type: "uuid", ref: "championship"},
				{ordinal: 4, name: "player_id", type: "uuid", ref: "player"},
				{ordinal: 5, name: "player_name", type: "string"},
				{ordinal: 6, name: "position", type: "string", cel: "this in ['', 'g', 'dr', 'dc', 'dl', 'dm', 'cm', 'am', 'fw']"},
				{ordinal: 7, name: "played", type: "int32", cel: "this >= 0"},
				{ordinal: 8, name: "started", type: "int32", cel: "this >= 0"},
				{ordinal: 9, name: "came_on", type: "int32", cel: "this >= 0"},
				{ordinal: 10, name: "bench", type: "int32", cel: "this >= 0"},
				{ordinal: 11, name: "minutes", type: "int32", cel: "this >= 0"},
				{ordinal: 12, name: "goals", type: "int32", cel: "this >= 0"},
				{ordinal: 13, name: "penalties", type: "int32", cel: "this >= 0"},
				{ordinal: 14, name: "own_goals", type: "int32", cel: "this >= 0"},
				{ordinal: 15, name: "yellow", type: "int32", cel: "this >= 0"},
				{ordinal: 16, name: "red", type: "int32", cel: "this >= 0"},
				{ordinal: 17, name: "championship_name", type: "string"},
				{ordinal: 18, name: "off_rating", type: "double", required: false},
				{ordinal: 19, name: "def_rating", type: "double", required: false},
				{ordinal: 20, name: "contribution", type: "double", required: false},
				{ordinal: 21, name: "contribution_per90", type: "double", required: false},
				{ordinal: 22, name: "goals_per90", type: "double", required: false},
				{ordinal: 23, name: "search_key", type: "string", generated: "replace(replace(replace(player_name, 'ı', 'i'), 'þ', 'th'), 'Þ', 'th')"},
			]
			indexes: [{on: "team_id"}]
		}
		TeamPlayerHistory: {
			id:         "0x8fdba800739aa0f7"
			table:      "team_player_history"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 3, name: "player_id", type: "uuid", ref: "player"},
				{ordinal: 4, name: "player_name", type: "string"},
				{ordinal: 5, name: "position", type: "string", cel: "this in ['', 'g', 'dr', 'dc', 'dl', 'dm', 'cm', 'am', 'fw']"},
				{ordinal: 6, name: "country", type: "string", required: false},
				{ordinal: 7, name: "is_current", type: "bool"},
				{ordinal: 8, name: "search_key", type: "string", generated: "replace(replace(replace(player_name, 'ı', 'i'), 'þ', 'th'), 'Þ', 'th')"},
			]
			indexes: [{on: "team_id"}]
		}
		Game: {
			id:         "0xa503999231c39ca2"
			table:      "game"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "phase_id", type: "uuid", ref: "phase"},
				{ordinal: 3, name: "round", type: "int32", required: false, cel: "this >= 1"},
				// The calendar day of the match where it was played; the kickoff instant
				// only when the hour is known, which archive games mostly are not.
				{ordinal: 4, name: "day", type: "date"},
				{ordinal: 5, name: "kickoff", type: "timestamp", required: false},
				{ordinal: 6, name: "home_id", type: "uuid", ref: "team"},
				{ordinal: 7, name: "away_id", type: "uuid", ref: "team"},
				// Whose ground: the home side's, neither, or — rarely — the away side's.
				{ordinal: 8, name: "home_field", type: "string", default: "'left'", cel: "this in ['left', 'neutral', 'right']"},
				{ordinal: 9, name: "played", type: "bool", default: "false"},
				{ordinal: 10, name: "home_score", type: "int32", required: false, cel: _score},
				{ordinal: 11, name: "away_score", type: "int32", required: false, cel: _score},
				{ordinal: 12, name: "home_aet", type: "int32", required: false, cel: _score},
				{ordinal: 13, name: "away_aet", type: "int32", required: false, cel: _score},
				{ordinal: 14, name: "home_pen", type: "int32", required: false, cel: _score},
				{ordinal: 15, name: "away_pen", type: "int32", required: false, cel: _score},
				{ordinal: 16, name: "stadium_id", type: "uuid", required: false, ref: "stadium"},
				{ordinal: 17, name: "referee_id", type: "uuid", required: false, ref: "referee"},
				{ordinal: 18, name: "attendance", type: "int32", required: false, cel: "this >= 0 && this <= 250000"},
				{ordinal: 19, name: "day_display", type: "string", generated: _dmy},
				{ordinal: 20, name: "kickoff_local", type: "string", generated: _hm},
				{ordinal: 21, name: "slug", type: "string", unique: true, default: "''", cel: "this.matches('^[a-z0-9]+(-[a-z0-9]+)*$')"},
				{ordinal: 22, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 23, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 24, name: "sync_status", type: "string", required: false, cel: "this in ['scheduled', 'in_progress', 'finished', 'postponed', 'cancelled', 'abandoned', 'awarded', 'unknown']"},
			]
			invariant: {cel: "this.home_id != this.away_id && this.played == (has(this.home_score) && has(this.away_score)) && has(this.home_score) == has(this.away_score) && has(this.home_aet) == has(this.away_aet) && has(this.home_pen) == has(this.away_pen) && (has(this.home_aet) == false || this.played) && (has(this.home_pen) == false || this.played)"}
			indexes:   [{on: "phase_id"}, {on: "home_id"}, {on: "away_id"}, {on: "day"}, {on: "referee_id"}, {on: "stadium_id"}]
		}
		Goal: {
			id:         "0xf2913e51cccaa056"
			table:      "goal"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "game_id", type: "uuid", ref: "game"},
				{ordinal: 3, name: "player_id", type: "uuid", ref: "player"},
				{ordinal: 4, name: "side", type: "string", cel: "this in ['home', 'away']"},
				// Optional: the archive records some goals of old seasons without one.
				{ordinal: 5, name: "minute", type: "int32", required: false, cel: "this >= 0 && this <= 130"},
				{ordinal: 6, name: "penalty", type: "bool", default: "false"},
				{ordinal: 7, name: "own_goal", type: "bool", default: "false"},
				{ordinal: 8, name: "aet", type: "bool", default: "false"},
				{ordinal: 9, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 10, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 11, name: "period", type: "string", required: false},
				{ordinal: 12, name: "added_time", type: "int32", required: false, cel: "this >= 0"},
				{ordinal: 13, name: "source_order", type: "int32", required: false, cel: "this >= 0"},
			]
			invariant: {cel: "this.penalty == false || this.own_goal == false"}
			indexes:   [{on: "game_id"}, {on: "player_id"}]
		}
		PlayerGame: {
			id:         "0xeba60899800e6f98"
			table:      "player_game"
			durability: "server"
			access:     {scope: "public"}
			uniques:    [{name: "uq_player_game", cols: ["game_id", "player_id"]}]
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "game_id", type: "uuid", ref: "game"},
				{ordinal: 3, name: "player_id", type: "uuid", ref: "player"},
				{ordinal: 4, name: "side", type: "string", cel: "this in ['home', 'away']"},
				{ordinal: 5, name: "on_minute", type: "int32", default: "0", cel: "this >= 0 && this <= 130"},
				{ordinal: 6, name: "off_minute", type: "int32", required: false, cel: "this >= 0 && this <= 130"},
				{ordinal: 7, name: "yellow", type: "bool", default: "false"},
				{ordinal: 8, name: "red", type: "bool", default: "false"},
				// Named among the substitutes and never brought on (ir
				// decision-bench).
				{ordinal: 9, name: "bench", type: "bool", default: "false"},
				// The game's day, kept by a trigger (services/database/sql/010).
				{ordinal: 10, name: "day", type: "date", required: false},
				{ordinal: 11, name: "day_display", type: "string", generated: _dmy},
				{ordinal: 12, name: "off_rating", type: "double", required: false},
				{ordinal: 13, name: "def_rating", type: "double", required: false},
				{ordinal: 14, name: "created_by", type: "uuid", required: false, ref: "app_user"},
				{ordinal: 15, name: "updated_by", type: "uuid", required: false, ref: "app_user"},
				// A second interval in a match suspended and resumed another
				// day (tools/archive/backfill-resumed-stints.sql).
				{ordinal: 16, name: "additional_on", type: "int32", required: false, cel: "this >= 0 && this <= 130"},
				{ordinal: 17, name: "additional_off", type: "int32", required: false, cel: "this >= 0 && this <= 130"},
			]
			invariant: {cel: "(this.bench == false || (this.on_minute == 0 && has(this.off_minute) == false)) && has(this.additional_on) == has(this.additional_off) && (has(this.additional_on) == false || (this.bench == false && has(this.off_minute) && this.on_minute < this.off_minute && this.off_minute < this.additional_on && this.additional_on < this.additional_off))"}
			indexes:   [{on: "player_id"}, {on: "game_id"}]
		}
		// A group's table, recounted by the standings stream from the games,
		// never typed (ir standings). Live and off the CDC publication, so the
		// stream that writes it cannot hear its own writes.
		Standing: {
			id:         "0x926e5bdae6121306"
			table:      "standing"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				// <group id>:<team id>
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "group_id", type: "uuid", ref: "stage_group"},
				{ordinal: 3, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 4, name: "team_name", type: "string"},
				{ordinal: 5, name: "position", type: "int32", cel: "this >= 1"},
				{ordinal: 6, name: "points", type: "int32"},
				{ordinal: 7, name: "played", type: "int32", cel: "this >= 0"},
				{ordinal: 8, name: "wins", type: "int32", cel: "this >= 0"},
				{ordinal: 9, name: "draws", type: "int32", cel: "this >= 0"},
				{ordinal: 10, name: "losses", type: "int32", cel: "this >= 0"},
				{ordinal: 11, name: "goals_for", type: "int32", cel: "this >= 0"},
				{ordinal: 12, name: "goals_against", type: "int32", cel: "this >= 0"},
				{ordinal: 13, name: "goal_diff", type: "int32"},
				// The last five results, oldest first: w, d, l, or empty.
				{ordinal: 14, name: "form1", type: "string", cel: "this in ['', 'w', 'd', 'l']"},
				{ordinal: 15, name: "form2", type: "string", cel: "this in ['', 'w', 'd', 'l']"},
				{ordinal: 16, name: "form3", type: "string", cel: "this in ['', 'w', 'd', 'l']"},
				{ordinal: 17, name: "form4", type: "string", cel: "this in ['', 'w', 'd', 'l']"},
				{ordinal: 18, name: "form5", type: "string", cel: "this in ['', 'w', 'd', 'l']"},
				// The narrowest zone the position falls in, or none.
				{ordinal: 19, name: "zone", type: "string", cel: "this in ['', 'champion', 'promotion', 'qualify', 'playoff', 'relegation'] || this.matches('^#[0-9a-fA-F]{6}$')"},
			]
			indexes: [{on: "group_id"}]
		}
		// A group's chances, written by the chances computation over the lake
		// (ir decision-chances): one line per team of the group, in its current
		// order, with what each final position and each of the group's zones is
		// worth to it.
		TeamChance: {
			id:         "0xd113a24abf038541"
			table:      "team_chance"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true},
				{ordinal: 2, name: "group_id", type: "uuid", ref: "stage_group"},
				{ordinal: 3, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 4, name: "team_name", type: "string"},
				{ordinal: 5, name: "rank", type: "int32", cel: "this >= 1"},
				{ordinal: 6, name: "points", type: "int32"},
				{ordinal: 7, name: "played", type: "int32", cel: "this >= 0"},
			]
			indexes: [{on: "group_id"}]
		}
		ZoneChance: {
			id:         "0xdb4e4660787b8728"
			table:      "zone_chance"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true},
				{ordinal: 2, name: "group_id", type: "uuid", ref: "stage_group"},
				{ordinal: 3, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 4, name: "zone_id", type: "uuid", ref: "zone"},
				// The zone's first position, which orders the columns.
				{ordinal: 5, name: "first", type: "int32", cel: "this >= 1"},
				{ordinal: 6, name: "percent", type: "double", cel: "this >= 0 && this <= 100.5"},
				// The zone's colour and the cell's heat, as the standings draw them.
				{ordinal: 7, name: "color", type: "string", cel: "this in ['champion', 'promotion', 'qualify', 'playoff', 'relegation'] || this.matches('^#[0-9a-fA-F]{6}$')"},
				{ordinal: 8, name: "band", type: "int32", cel: "this >= 0 && this <= 4"},
				// Its last position: zones sharing a first are ordered by it.
				{ordinal: 9, name: "last", type: "int32", cel: "this >= 1"},
				// For a cell that shows 0, whether the zone can still be reached
				// (ir decision-chances); empty for every other cell.
				{ordinal: 10, name: "reach", type: "string", cel: "this in ['', 'impossible', 'reachable', 'undecided']"},
				// At 100, the chance outside the zone that 100 - x cannot hold.
				{ordinal: 11, name: "outside_percent", type: "double", default: "0", cel: "this >= 0 && this <= 100"},
			]
			indexes: [{on: "group_id"}]
		}
		PositionChance: {
			id:         "0xdf842a9ab21d8ec3"
			table:      "position_chance"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true},
				{ordinal: 2, name: "group_id", type: "uuid", ref: "stage_group"},
				{ordinal: 3, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 4, name: "position", type: "int32", cel: "this >= 1"},
				{ordinal: 5, name: "percent", type: "double", cel: "this >= 0 && this <= 100.5"},
				// The heat the cell is drawn with: 0 unlikely … 4 likely.
				{ordinal: 6, name: "band", type: "int32", cel: "this >= 0 && this <= 4"},
				// Whether this is the team's position now.
				{ordinal: 7, name: "current", type: "bool"},
				// For a cell that shows 0, whether the position can still be
				// reached (ir decision-chances); empty for every other cell.
				{ordinal: 8, name: "reach", type: "string", cel: "this in ['', 'impossible', 'reachable', 'undecided']"},
			]
			indexes: [{on: "group_id"}]
		}
		// What a game's result can still change, written by the chances
		// computation (ir decision-chances): odds-rust's game importance, per side.
		GameImportance: {
			id:         "0xd6038ae1ca7e0e64"
			table:      "game_importance"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, ref: "game"},
				{ordinal: 2, name: "home", type: "double", required: false, cel: "this >= 0"},
				{ordinal: 3, name: "away", type: "double", required: false, cel: "this >= 0"},
			]
		}
		// A team's strength on a day, written by the ratings computation (ir
		// decision-ratings): upstream's SPI, refit as the archive grows. The
		// chances read it for each game's expected goals.
		TeamRating: {
			id:         "0xe0bdc3160f737f46"
			table:      "team_rating"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true},
				{ordinal: 2, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 3, name: "measure_date", type: "date"},
				{ordinal: 4, name: "offense", type: "double"},
				{ordinal: 5, name: "defense", type: "double"},
				{ordinal: 6, name: "rating", type: "double", cel: "this >= 0 && this <= 100"},
			]
			indexes: [{on: "team_id"}]
		}
		// A player's rating from every minute he played, written by the ratings
		// computation (upstream's player ratings).
		PlayerRating: {
			id:         "0xd7098e87ab67f7eb"
			table:      "player_rating"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, ref: "player"},
				{ordinal: 2, name: "rating", type: "double"},
				{ordinal: 3, name: "off_rating", type: "double", required: false},
				{ordinal: 4, name: "def_rating", type: "double", required: false},
			]
		}
		// Phase-level RPS tombstone; ordinal 2 is retired.
		RatingEval: {
			id:         "0xf8a29784e425c143"
			table:      "rating_eval"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, ref: "phase"},
				{ordinal: 2, name: "rps", type: "double", retired: true},
			]
		}
		// One game as every list shows it, its names written beside its ids by the
		// game-cards stream. Flag settings and countries join their owners (ir
		// decision-local-reads). Keyed by the game, and gone with it.
		GameCard: {
			id:         "0xc922f963c8b2479d"
			table:      "game_card"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, ref: "game"},
				{ordinal: 2, name: "phase_id", type: "uuid", ref: "phase"},
				{ordinal: 3, name: "championship_id", type: "uuid", ref: "championship"},
				{ordinal: 4, name: "round", type: "int32", required: false, cel: "this >= 1"},
				{ordinal: 5, name: "day", type: "date"},
				{ordinal: 6, name: "kickoff", type: "timestamp", required: false},
				{ordinal: 7, name: "played", type: "bool"},
				{ordinal: 8, name: "home_id", type: "uuid", ref: "team"},
				{ordinal: 9, name: "away_id", type: "uuid", ref: "team"},
				{ordinal: 10, name: "home_name", type: "string"},
				{ordinal: 11, name: "away_name", type: "string"},
				{ordinal: 12, name: "home_score", type: "int32", required: false, cel: _score},
				{ordinal: 13, name: "away_score", type: "int32", required: false, cel: _score},
				{ordinal: 14, name: "home_aet", type: "int32", required: false, cel: _score},
				{ordinal: 15, name: "away_aet", type: "int32", required: false, cel: _score},
				{ordinal: 16, name: "home_pen", type: "int32", required: false, cel: _score},
				{ordinal: 17, name: "away_pen", type: "int32", required: false, cel: _score},
				{ordinal: 18, name: "championship_name", type: "string"},
				{ordinal: 19, name: "phase_name", type: "string"},
				{ordinal: 20, name: "stadium_name", type: "string", required: false},
				{ordinal: 21, name: "referee_name", type: "string", required: false},
				{ordinal: 22, name: "attendance", type: "int32", required: false, cel: "this >= 0 && this <= 250000"},
				{ordinal: 23, name: "day_display", type: "string", generated: _dmy},
				{ordinal: 24, name: "kickoff_local", type: "string", generated: _hm},
				{ordinal: 25, name: "stadium_id", type: "uuid", required: false, ref: "stadium"},
				{ordinal: 26, name: "referee_id", type: "uuid", required: false, ref: "referee"},
				{ordinal: 27, name: "home_upcoming_rank", type: "int32", default: "0", retired: true},
				{ordinal: 28, name: "home_recent_rank", type: "int32", default: "0", retired: true},
				{ordinal: 29, name: "home_upcoming_group", type: "bool", default: "false", retired: true},
				{ordinal: 30, name: "home_recent_group", type: "bool", default: "false", retired: true},
				{ordinal: 31, name: "show_country", type: "bool", default: "false", retired: true},
				{ordinal: 32, name: "home_country", type: "string", default: "''", retired: true},
				{ordinal: 33, name: "away_country", type: "string", default: "''", retired: true},
			]
			indexes: [{on: "phase_id"}, {on: "day"}, {on: "stadium_id"}, {on: "referee_id"}]
		}
		// The homepage's two twenty-card feeds, selected when read: a request-time
		// view over GameCard (047_home_games_at_read.sql), never stored.
		HomeGameCard: {
			id:         "0x86cf93d86b91d654"
			table:      "home_feed"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, ref: "game"},
				{ordinal: 2, name: "phase_id", type: "uuid", ref: "phase"},
				{ordinal: 3, name: "championship_id", type: "uuid", ref: "championship"},
				{ordinal: 4, name: "round", type: "int32", required: false, cel: "this >= 1"},
				{ordinal: 5, name: "day", type: "date"},
				{ordinal: 6, name: "kickoff", type: "timestamp", required: false},
				{ordinal: 7, name: "played", type: "bool"},
				{ordinal: 8, name: "home_id", type: "uuid", ref: "team"},
				{ordinal: 9, name: "away_id", type: "uuid", ref: "team"},
				{ordinal: 10, name: "home_name", type: "string"},
				{ordinal: 11, name: "away_name", type: "string"},
				{ordinal: 12, name: "home_score", type: "int32", required: false, cel: _score},
				{ordinal: 13, name: "away_score", type: "int32", required: false, cel: _score},
				{ordinal: 14, name: "home_aet", type: "int32", required: false, cel: _score},
				{ordinal: 15, name: "away_aet", type: "int32", required: false, cel: _score},
				{ordinal: 16, name: "home_pen", type: "int32", required: false, cel: _score},
				{ordinal: 17, name: "away_pen", type: "int32", required: false, cel: _score},
				{ordinal: 18, name: "championship_name", type: "string"},
				{ordinal: 19, name: "phase_name", type: "string"},
				{ordinal: 20, name: "stadium_name", type: "string", required: false},
				{ordinal: 21, name: "referee_name", type: "string", required: false},
				{ordinal: 22, name: "attendance", type: "int32", required: false, cel: "this >= 0 && this <= 250000"},
				{ordinal: 23, name: "day_display", type: "string", generated: _dmy},
				{ordinal: 24, name: "kickoff_local", type: "string", generated: _hm},
				{ordinal: 25, name: "stadium_id", type: "uuid", required: false, ref: "stadium"},
				{ordinal: 26, name: "referee_id", type: "uuid", required: false, ref: "referee"},
				{ordinal: 27, name: "home_upcoming_rank", type: "int32", default: "0", cel: "this >= 0 && this <= 20"},
				{ordinal: 28, name: "home_recent_rank", type: "int32", default: "0", cel: "this >= 0 && this <= 20"},
				{ordinal: 29, name: "home_upcoming_group", type: "bool", default: "false"},
				{ordinal: 30, name: "home_recent_group", type: "bool", default: "false"},
				{ordinal: 31, name: "show_country", type: "bool", default: "false", retired: true},
				{ordinal: 32, name: "home_country", type: "string", default: "''", retired: true},
				{ordinal: 33, name: "away_country", type: "string", default: "''", retired: true},
				{ordinal: 34, name: "home_highlighted", type: "bool", default: "false"},
				{ordinal: 35, name: "home_new_day", type: "bool", default: "false"},
			]
		}
		// The matches page syncs only its two chronological forty-card feeds.
		MatchesGameCard: {
			id:         "0x87ef7c2b79e4b4e4"
			table:      "matches_game_card"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, ref: "game"},
				{ordinal: 2, name: "phase_id", type: "uuid", ref: "phase"},
				{ordinal: 3, name: "championship_id", type: "uuid", ref: "championship"},
				{ordinal: 4, name: "round", type: "int32", required: false, cel: "this >= 1"},
				{ordinal: 5, name: "day", type: "date"},
				{ordinal: 6, name: "kickoff", type: "timestamp", required: false},
				{ordinal: 7, name: "played", type: "bool"},
				{ordinal: 8, name: "home_id", type: "uuid", ref: "team"},
				{ordinal: 9, name: "away_id", type: "uuid", ref: "team"},
				{ordinal: 10, name: "home_name", type: "string"},
				{ordinal: 11, name: "away_name", type: "string"},
				{ordinal: 12, name: "home_score", type: "int32", required: false, cel: _score},
				{ordinal: 13, name: "away_score", type: "int32", required: false, cel: _score},
				{ordinal: 14, name: "home_aet", type: "int32", required: false, cel: _score},
				{ordinal: 15, name: "away_aet", type: "int32", required: false, cel: _score},
				{ordinal: 16, name: "home_pen", type: "int32", required: false, cel: _score},
				{ordinal: 17, name: "away_pen", type: "int32", required: false, cel: _score},
				{ordinal: 18, name: "championship_name", type: "string"},
				{ordinal: 19, name: "phase_name", type: "string"},
				{ordinal: 20, name: "stadium_name", type: "string", required: false},
				{ordinal: 21, name: "referee_name", type: "string", required: false},
				{ordinal: 22, name: "attendance", type: "int32", required: false, cel: "this >= 0 && this <= 250000"},
				{ordinal: 23, name: "day_display", type: "string", generated: _dmy},
				{ordinal: 24, name: "kickoff_local", type: "string", generated: _hm},
				{ordinal: 25, name: "stadium_id", type: "uuid", required: false, ref: "stadium"},
				{ordinal: 26, name: "referee_id", type: "uuid", required: false, ref: "referee"},
				{ordinal: 27, name: "home_upcoming_rank", type: "int32", default: "0", retired: true},
				{ordinal: 28, name: "home_recent_rank", type: "int32", default: "0", retired: true},
				{ordinal: 29, name: "home_upcoming_group", type: "bool", default: "false", retired: true},
				{ordinal: 30, name: "home_recent_group", type: "bool", default: "false", retired: true},
				{ordinal: 31, name: "show_country", type: "bool", default: "false", retired: true},
				{ordinal: 32, name: "home_country", type: "string", default: "''", retired: true},
				{ordinal: 33, name: "away_country", type: "string", default: "''", retired: true},
			]
			indexes: [{on: "championship_id"}]
		}
		// One game from one of its teams' side: the opponent, where, and how it
		// went for this team (ir decision-local-reads).
		TeamGame: {
			id:         "0x91f9338be221f43d"
			table:      "team_game"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				// <team id>:<game id>
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 3, name: "game_id", type: "uuid", ref: "game"},
				{ordinal: 4, name: "side", type: "string", cel: "this in ['home', 'away']"},
				{ordinal: 5, name: "opponent_id", type: "uuid", ref: "team"},
				{ordinal: 6, name: "opponent_name", type: "string"},
				{ordinal: 7, name: "championship_id", type: "uuid", ref: "championship"},
				{ordinal: 8, name: "championship_name", type: "string"},
				{ordinal: 9, name: "day", type: "date"},
				{ordinal: 10, name: "kickoff", type: "timestamp", required: false},
				{ordinal: 11, name: "played", type: "bool"},
				{ordinal: 12, name: "goals_for", type: "int32", required: false, cel: _score},
				{ordinal: 13, name: "goals_against", type: "int32", required: false, cel: _score},
				// The regular-time result for this team, empty until played.
				{ordinal: 14, name: "result", type: "string", cel: "this in ['', 'w', 'd', 'l']"},
				{ordinal: 15, name: "day_display", type: "string", generated: _dmy},
				{ordinal: 16, name: "kickoff_local", type: "string", generated: _hm},
				{ordinal: 17, name: "show_country", type: "bool", default: "false", retired: true},
				{ordinal: 18, name: "opponent_country", type: "string", default: "''", retired: true},
				{ordinal: 19, name: "category_id", type: "uuid", required: false, ref: "category"},
				{ordinal: 20, name: "phase_key", type: "string"},
				{ordinal: 21, name: "category_key", type: "string"},
				{ordinal: 22, name: "fixture_available", type: "bool", default: "true"},
			]
			indexes: [{on: "team_id"}, {on: "game_id"}]
		}
		// What a signed-in reader said about a game (ir decision-comments).
		Comment: {
			id:         "0x9d5b62b134186fd8"
			table:      "comment"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "game_id", type: "uuid", ref: "game"},
				// The author; its name is the table's so a byline is a local embed.
				{ordinal: 3, name: "app_user_id", type: "uuid", ref: "app_user", default: "auth_uid()"},
				{ordinal: 4, name: "body", type: "string", cel: "this.trim().size() > 0 && this.size() <= 1000"},
				{ordinal: 5, name: "created_at", type: "timestamp", default: "now()"},
			]
			indexes: [{on: "game_id"}]
		}
		// A comment being written, one per game, held by the tab and moved by the
		// composer machine.
		CommentDraft: {
			id:         "0xa0ef4bf8391c0c4e"
			table:      "comment_draft"
			durability: "tab"
			fields: [
				// The game's id.
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "body", type: "string", default: "''", cel: "this.size() <= 1000"},
				{ordinal: 3, name: "state", type: "string", default: "'writing'", cel: "this in ['writing', 'sending', 'refused']"},
			]
		}
		// The grant that makes a reader an editor (ir decision-editing): given
		// out of band, and synced to its holder alone.
		Editor: {
			id:         "0xdd205e5b35051510"
			table:      "editor"
			durability: "server"
			access:     {scope: "private", owner: "app_user_id"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "app_user_id", type: "uuid", ref: "app_user", unique: true},
			]
		}
		// A game being corrected, one per game, held by the tab and moved by the
		// editor machine; it starts from the game it is nested in.
		GameEdit: {
			id:         "0xe8e8f26032b30c03"
			table:      "game_edit"
			durability: "tab"
			fields: [
				// The game's id.
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "state", type: "string", default: "'editing'", cel: "this in ['editing', 'saving', 'refused']"},
				{ordinal: 3, name: "played", type: "bool", required: false},
				{ordinal: 4, name: "home_score", type: "int32", required: false},
				{ordinal: 5, name: "away_score", type: "int32", required: false},
				{ordinal: 6, name: "attendance", type: "int32", required: false},
				{ordinal: 7, name: "stadium_id", type: "string", required: false},
				{ordinal: 8, name: "referee_id", type: "string", required: false},
				// The goal being added: its side, minute and scorer.
				{ordinal: 9, name: "goal_minute", type: "int32", required: false},
				{ordinal: 10, name: "goal_player_id", type: "string", required: false},
				// The sides' names, for the labels: a draft binds its own row.
				{ordinal: 11, name: "home_name", type: "string", required: false},
				{ordinal: 12, name: "away_name", type: "string", required: false},
				{ordinal: 13, name: "stadium_q", type: "string", default: "''", cel: "this.size() <= 80"},
				{ordinal: 14, name: "referee_q", type: "string", default: "''", cel: "this.size() <= 80"},
				{ordinal: 15, name: "stadium_q_key", type: "string", default: "''", cel: "this.size() <= 160"},
				{ordinal: 16, name: "referee_q_key", type: "string", default: "''", cel: "this.size() <= 160"},
			]
		}
		// A player's season for one team in one championship, recounted by the
		// player-stats stream from the line-ups and goals (ir
		// decision-player-stats).
		PlayerStat: {
			id:         "0xb51a5cb741600107"
			table:      "player_stat"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				// <championship id>:<team id>:<player id>
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "championship_id", type: "uuid", ref: "championship"},
				{ordinal: 3, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 4, name: "player_id", type: "uuid", ref: "player"},
				{ordinal: 5, name: "player_name", type: "string"},
				{ordinal: 6, name: "position", type: "string", cel: "this in ['', 'g', 'dr', 'dc', 'dl', 'dm', 'cm', 'am', 'fw']"},
				{ordinal: 7, name: "played", type: "int32", cel: "this >= 0"},
				{ordinal: 8, name: "started", type: "int32", cel: "this >= 0"},
				{ordinal: 9, name: "came_on", type: "int32", cel: "this >= 0"},
				{ordinal: 10, name: "bench", type: "int32", cel: "this >= 0"},
				{ordinal: 11, name: "minutes", type: "int32", cel: "this >= 0"},
				{ordinal: 12, name: "goals", type: "int32", cel: "this >= 0"},
				{ordinal: 13, name: "penalties", type: "int32", cel: "this >= 0"},
				{ordinal: 14, name: "own_goals", type: "int32", cel: "this >= 0"},
				{ordinal: 15, name: "yellow", type: "int32", cel: "this >= 0"},
				{ordinal: 16, name: "red", type: "int32", cel: "this >= 0"},
				{ordinal: 17, name: "championship_name", type: "string"},
				{ordinal: 18, name: "team_name", type: "string"},
				{ordinal: 19, name: "off_rating", type: "double", required: false},
				{ordinal: 20, name: "def_rating", type: "double", required: false},
				{ordinal: 21, name: "contribution", type: "double", required: false},
				{ordinal: 22, name: "contribution_per90", type: "double", required: false},
				{ordinal: 23, name: "goals_per90", type: "double", required: false},
				{ordinal: 24, name: "search_key", type: "string", default: "''"},
			]
			indexes: [{on: "player_id"}, {on: "team_id"}]
		}
		// A phase's current round and the next, recounted by the rounds stream
		// (ir decision-phase-round).
		PhaseRound: {
			id:         "0xe326676ae2b1bd9a"
			table:      "phase_round"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				// The phase's id, as text: one row per phase.
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "phase_id", type: "uuid", ref: "phase"},
				{ordinal: 3, name: "current", type: "int32", cel: "this >= 1"},
				{ordinal: 4, name: "next", type: "int32", required: false, cel: "this >= 1"},
			]
		}
		// Which list the games page shows, held by the tab and switched by a
		// machine (ir decision-machines).
		GamesView: {
			id:         "0xb03036305d7807fe"
			table:      "games_view"
			durability: "tab"
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true, cel: "this.size() > 0 && this.size() <= 16"},
				{ordinal: 2, name: "state", type: "string", default: "'upcoming'", cel: "this in ['upcoming', 'results']"},
			]
			seed: [{id: "games", state: "upcoming"}]
		}
		// A directory's search, one row per directory (teams, stadiums, referees),
		// held by the tab and written by a machine (ir decision-catalog-tab).
		DirectoryFilter: {
			id:         "0xae1a2e56ca75c9e6"
			table:      "directory_filter"
			durability: "tab"
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true, cel: "this.size() > 0 && this.size() <= 16"},
				{ordinal: 2, name: "q", type: "string", default: "''", cel: "this.size() <= 80"},
				{ordinal: 3, name: "state", type: "string", default: "'browsing'", cel: "this in ['browsing']"},
				{ordinal: 4, name: "offset", type: "int32", default: "0", cel: "this >= 0"},
				{ordinal: 5, name: "next_offset", type: "int32", default: "40", cel: "this >= 1"},
				{ordinal: 6, name: "page", type: "int32", default: "1", cel: "this >= 1"},
				{ordinal: 7, name: "country", type: "string", default: "''", cel: "this.size() <= 60"},
				{ordinal: 8, name: "q_key", type: "string", default: "''", cel: "this.size() <= 160"},
				{ordinal: 9, name: "country_key", type: "string", default: "''", cel: "this.size() <= 120"},
				{ordinal: 10, name: "region_q", type: "string", default: "''", cel: "this.size() <= 80"},
				{ordinal: 11, name: "region_key", type: "string", default: "''", cel: "this.size() <= 160"},
				{ordinal: 12, name: "region_selection", type: "string", default: "'*'", cel: "this.size() <= 60"},
				{ordinal: 13, name: "country_selection", type: "string", default: "'*'", cel: "this.size() <= 60"},
				{ordinal: 14, name: "team_type", type: "string", default: "'club'", cel: "this in ['club', 'national']"},
			]
			seed: [{id: "teams", q: "", country: "", q_key: "", country_key: "", region_q: "", region_key: "", region_selection: "*", country_selection: "*", team_type: "club", state: "browsing", offset: 0, next_offset: 40, page: 1}, {id: "stadiums", q: "", country: "", q_key: "", country_key: "", region_q: "", region_key: "", region_selection: "*", country_selection: "*", team_type: "club", state: "browsing", offset: 0, next_offset: 40, page: 1}, {id: "referees", q: "", country: "", q_key: "", country_key: "", region_q: "", region_key: "", region_selection: "*", country_selection: "*", team_type: "club", state: "browsing", offset: 0, next_offset: 40, page: 1}]
		}
		// The catalogue's search, held by the tab: what a reader typed survives a
		// trip to a championship and back, and belongs to nobody else.
		CatalogFilter: {
			id:         "0xe858e7ade293bca2"
			table:      "catalog_filter"
			durability: "tab"
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true, cel: "this.size() > 0 && this.size() <= 16"},
				{ordinal: 2, name: "q", type: "string", default: "''", cel: "this.size() <= 80"},
				// A pattern over Championship.region: empty is every level.
				{ordinal: 3, name: "region", type: "string", default: "''", cel: "this in ['', 'world', 'continental', 'national']"},
				// The search machine's state (ir decision-catalog-tab).
				{ordinal: 4, name: "state", type: "string", default: "'browsing'", cel: "this in ['browsing']"},
				{ordinal: 5, name: "offset", type: "int32", default: "0", cel: "this >= 0"},
				{ordinal: 6, name: "next_offset", type: "int32", default: "40", cel: "this >= 1"},
				{ordinal: 7, name: "page", type: "int32", default: "1", cel: "this >= 1"},
				{ordinal: 8, name: "q_key", type: "string", default: "''", cel: "this.size() <= 160"},
			]
			seed: [{id: "catalog", q: "", q_key: "", region: "", state: "browsing", offset: 0, next_offset: 40, page: 1}]
		}
		TeamComment: {
			id:         "0xec225aa743df8214"
			table:      "team_comment"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "uuid", pk: true, default: "gen_random_uuid()"},
				{ordinal: 2, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 3, name: "app_user_id", type: "uuid", ref: "app_user", default: "auth_uid()"},
				{ordinal: 4, name: "body", type: "string", cel: "this.trim().size() > 0 && this.size() <= 1000"},
				{ordinal: 5, name: "created_at", type: "timestamp", default: "now()"},
			]
			indexes: [{on: "team_id"}]
		}
		TeamCommentDraft: {
			id:         "0xca07330d6663ef60"
			table:      "team_comment_draft"
			durability: "tab"
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "body", type: "string", default: "''", cel: "this.size() <= 1000"},
				{ordinal: 3, name: "state", type: "string", default: "'writing'", cel: "this in ['writing', 'sending', 'refused']"},
			]
		}
		TeamCampaignPoint: {
			id:         "0x9baa066851e521e0"
			table:      "team_campaign_point"
			durability: "server"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "group_id", type: "uuid", ref: "stage_group"},
				{ordinal: 3, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 4, name: "game_id", type: "uuid", ref: "game"},
				{ordinal: 5, name: "sequence", type: "int32", cel: "this >= 1"},
				{ordinal: 6, name: "day", type: "date"},
				{ordinal: 7, name: "points", type: "int32"},
				{ordinal: 8, name: "position", type: "int32", cel: "this >= 1"},
				{ordinal: 9, name: "result", type: "string", cel: "this in ['w', 'd', 'l']"},
			]
		}
		TeamOddsHistory: {
			id:         "0xbef4d34708f58150"
			table:      "team_odds_history"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "group_id", type: "uuid", ref: "stage_group"},
				{ordinal: 3, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 4, name: "recorded_on", type: "date"},
				{ordinal: 5, name: "captured_at", type: "timestamp", required: false},
				{ordinal: 6, name: "position", type: "int32", cel: "this >= 1"},
				{ordinal: 7, name: "percent", type: "double", cel: "this >= 0 && this <= 100"},
				{ordinal: 8, name: "source", type: "string", cel: "this in ['imported', 'computed']"},
				// A computed 0 the estimator proved out of reach (ir decision-chances).
				{ordinal: 9, name: "impossible", type: "bool", default: "false"},
			]
			indexes: [{on: "group_id"}, {on: "team_id"}]
		}
		TeamRatingChart: {
			id:         "0xee726246d2463572"
			table:      "team_rating_chart"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 3, name: "period", type: "string", cel: "this in ['1m', '3m', '6m', '1y', '5y', 'all']"},
				{ordinal: 4, name: "series_json", type: "string"},
			]
			indexes: [{on: "team_id"}]
		}
		TeamOddsChart: {
			id:         "0xc3d5774bc952a01a"
			table:      "team_odds_chart"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "group_id", type: "uuid", ref: "stage_group"},
				{ordinal: 3, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 4, name: "zone_id", type: "uuid", ref: "zone"},
				{ordinal: 5, name: "series_json", type: "string"},
			]
			indexes: [{on: "group_id"}, {on: "team_id"}]
		}
		TeamRosterTotal: {
			id:         "0xcb46033cabbd7525"
			table:      "team_roster_total"
			durability: "live"
			access:     {scope: "public"}
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "team_id", type: "uuid", ref: "team"},
				{ordinal: 3, name: "championship_id", type: "uuid", ref: "championship"},
				{ordinal: 4, name: "championship_name", type: "string"},
				{ordinal: 5, name: "played", type: "int32", cel: "this >= 0"},
				{ordinal: 6, name: "started", type: "int32", cel: "this >= 0"},
				{ordinal: 7, name: "came_on", type: "int32", cel: "this >= 0"},
				{ordinal: 8, name: "bench", type: "int32", cel: "this >= 0"},
				{ordinal: 9, name: "minutes", type: "int32", cel: "this >= 0"},
				{ordinal: 10, name: "goals", type: "int32", cel: "this >= 0"},
				{ordinal: 11, name: "penalties", type: "int32", cel: "this >= 0"},
				{ordinal: 12, name: "own_goals", type: "int32", cel: "this >= 0"},
				{ordinal: 13, name: "yellow", type: "int32", cel: "this >= 0"},
				{ordinal: 14, name: "red", type: "int32", cel: "this >= 0"},
				{ordinal: 15, name: "off_rating", type: "double", required: false},
				{ordinal: 16, name: "def_rating", type: "double", required: false},
				{ordinal: 17, name: "contribution", type: "double", required: false},
				{ordinal: 18, name: "contribution_per90", type: "double", required: false},
				{ordinal: 19, name: "goals_per90", type: "double", required: false},
			]
			indexes: [{on: "team_id"}]
		}
		TeamChartState: {
			id:         "0xd717db218a646b83"
			table:      "team_chart_state"
			durability: "tab"
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "group_id", type: "uuid"},
				{ordinal: 3, name: "team_id", type: "uuid"},
				{ordinal: 4, name: "compare_id", type: "uuid"},
				{ordinal: 5, name: "metric", type: "string", default: "'points'", cel: "this in ['points']"},
				{ordinal: 6, name: "series_json", type: "string", default: "'{}'"},
				{ordinal: 7, name: "game_prefix", type: "string", default: "'/jogo/'"},
				{ordinal: 8, name: "range_from", type: "string", default: "''", retired: true},
				{ordinal: 9, name: "range_to", type: "string", default: "''", retired: true},
				{ordinal: 10, name: "context_json", type: "string", default: "'{}'"},
			]
		}
		ArchivePage: {
			id:         "0x93cef5ac14f2a64a"
			table:      "archive_page"
			durability: "tab"
			fields: [
				{ordinal: 1, name: "id", type: "string", pk: true},
				{ordinal: 2, name: "owner_id", type: "uuid"},
				{ordinal: 3, name: "offset", type: "int32", default: "0", cel: "this >= 0"},
				{ordinal: 4, name: "next_offset", type: "int32", default: "40", cel: "this >= 0"},
				{ordinal: 5, name: "page", type: "int32", default: "1", cel: "this >= 1"},
				{ordinal: 6, name: "state", type: "string", default: "'browsing'", cel: "this in ['browsing']"},
				{ordinal: 7, name: "q", type: "string", default: "''", cel: "this.size() <= 80"},
				{ordinal: 8, name: "q_key", type: "string", default: "''", cel: "this.size() <= 160"},
				{ordinal: 9, name: "sort", type: "string", default: "'name'", cel: "this in ['name', 'played', 'minutes', 'goals', 'goals_per90', 'contribution', 'contribution_per90', 'rating']"},
				{ordinal: 10, name: "period", type: "string", default: "'1y'", cel: "this in ['1m', '3m', '6m', '1y', '5y', 'all']"},
				{ordinal: 11, name: "side", type: "string", default: "'*'", cel: "this in ['*', 'home', 'away']"},
				{ordinal: 12, name: "phase", type: "string", default: "'*'"},
				{ordinal: 13, name: "category", type: "string", default: "'*'"},
				{ordinal: 14, name: "championship_id", type: "uuid", required: false},
				{ordinal: 15, name: "country", type: "string", default: "''"},
				{ordinal: 16, name: "country_key", type: "string", default: "''"},
				{ordinal: 17, name: "region", type: "string", default: "'*'"},
				{ordinal: 18, name: "position", type: "string", default: "'*'"},
				{ordinal: 19, name: "minimum_minutes", type: "int32", default: "0", cel: "this >= 0 && this <= 1000000"},
				{ordinal: 20, name: "played", type: "string", default: "'true'", cel: "this in ['*', 'true', 'false']"},
				{ordinal: 21, name: "team_id", type: "uuid", required: false},
				{ordinal: 22, name: "week", type: "string", default: "'*'"},
				{ordinal: 23, name: "week_day", type: "string", default: "''"},
				{ordinal: 24, name: "round", type: "string", default: "'*'"},
				{ordinal: 25, name: "round_value", type: "string", default: "''"},
				{ordinal: 26, name: "csv_rows", type: "string", default: "'[]'"},
				{ordinal: 27, name: "date_from", type: "string", default: "''", cel: "this.size() <= 10"},
				{ordinal: 28, name: "date_to", type: "string", default: "''", cel: "this.size() <= 10"},
				{ordinal: 29, name: "series_json", type: "string", default: "'{}'"},
				{ordinal: 30, name: "page_origin", type: "int32", default: "0", cel: "this >= 0"},
				{ordinal: 31, name: "page_size", type: "int32", default: "40", cel: "this >= 1 && this <= 40"},
				{ordinal: 32, name: "since", type: "string", default: "''", cel: "this.size() <= 10", admits: [strings.Repeat("a", 10)], refuses: [strings.Repeat("a", 11)]},
			]
		}
	}

	// A reader is a silent guest: the archive is read without a sign-in, and
	// public rows are the signed-in role's to read (ir decision-guest-reading).
	capabilities: resources: map: {
		kind:   "frame"
		source: "https://www.openstreetmap.org"
		note:   "the sandboxed match map presents the two clubs' declared locations"
	}

	capabilities: resources: footballImages: {
		kind:   "img"
		source: "https://d24oxbyqb2c11t.cloudfront.net"
		note:   "the archive serves club logos, player photos and country flags from its image CDN"
	}

	capabilities: auth: {required: false, service: "/auth"}

	surface: design: (pronto.#DesignMd & {text: _designMd}).design

	state: duckstreams: standings: {
		name:       "standings"
		ir:         "standings"
		backend:    "compute"
		src:        "computations/standings.js"
		risingwave: "duckstream/standings.risingwave.json"
		steps:      "duckstream/bounded-standings.ts"
		endowments: ["TextEncoder"]
		sources: football: {entities: ["Championship", "Phase", "Group", "TeamGroup", "Team", "Game", "Zone"], read: "snapshot"}
		sinks: standings:  {entity: "Standing", write: "replace", version: "latest", transaction: "standings"}
	}
	// What production's database ran 005-010 with: its tables, the entities its
	// migrations install as views over a dropped placeholder, and the SofaScore
	// reducers' seats, which the actors step installs at initdb. A later entity
	// arrives in a dated migration of its own.
	state: baseline: {
		entities: [
			"DayTick", "AppUser", "Category", "Championship", "HomeChampionship", "Phase", "Group", "Zone", "Stadium", "Team",
			"TeamChampionship", "TeamGroup", "Referee", "GeographyRegion", "GeographyCountry", "TeamDirectory", "Player", "TeamPlayer",
			"TeamRoster", "TeamPlayerHistory", "Game", "Goal", "PlayerGame", "Standing", "TeamChance", "ZoneChance", "PositionChance",
			"GameImportance", "TeamRating", "PlayerRating", "RatingEval", "GameCard", "HomeGameCard", "MatchesGameCard", "TeamGame",
			"Comment", "Editor", "PlayerStat", "PhaseRound", "TeamComment", "TeamCampaignPoint", "TeamOddsHistory", "TeamRatingChart",
			"TeamOddsChart", "TeamRosterTotal", "UserBiography", "ChampionshipAttendance", "CommunityAccess", "GameArchive", "GameChange",
			"MatchHeadToHead", "MatchLineup", "MatchLocation", "MatchProbability", "MatchRecentResult", "MatchesStart", "PhaseClone",
			"PhaseDirectory", "PlayerAppearance", "PlayerDirectory", "PlayerMerge", "TeamOddsProgress", "UserAvatar", "UserDirectory",
			"UserPendingUpload", "SofaResourceSeat", "SofaProviderSeat",
		]
		after: "20261108"
		arrived: {
			OddsHistoryInput:  "20261203"
			OddsHistoryResult: "20261203"
			RatingPublication: "20261203"
			RatingRequest:     "20261203"
		}
		// 20261113_sofa_request_job_keys, 20261113_sofa_request_once,
		// 20261121_sofa_request_seeds and 20261218_sofa_request_end_invocation
		// carry the request since its release.
		carried: {
			"20261108_sofa_request": "9a3c5be36cc2aa3a404cf50c8c1d403ea2a265ba261ccefecf2f64d5b804710c"
			"20261108_sofa_tick":    "4c126e37a2637a0eac325414cb6fa7c91c3b3f9fd9baaaaa467df688e5fd9f52"
			"20261108_substitution": "93b53737747ce368d5286fc4c2aa22b9b8ded7fa430a3cdd2f27785b8f46bba5"
		}
	}
	state: rawMigrations: [
		{name: "003_rls.sql", src: "services/database/sql/003_rls.sql"},
		{name: "004_types.sql", src: "migrations/baseline/004_types.sql"},
		// As deployed before atomic RLS DDL (#2444); live directories check its digest.
		{name: "005_create_tables.sql", src: "migrations/baseline/005_create_tables.sql"},
		{name: "006_policies.sql", src: "migrations/baseline/006_policies.sql"},
		{name: "008_publication.sql", src: "migrations/baseline/008_publication.sql"},
		{name: "009_functions.sql", src: "migrations/baseline/009_functions.sql"},
		// The actors step a live database ran; the engines since are carried after it.
		{name: "063_mecha_actors.sql", src: "migrations/baseline/063_mecha_actors.sql"},
		{name: "010_game_days.sql", src: "services/database/sql/010_game_days.sql"},
		{name: "011_comment_writes.sql", src: "services/database/sql/011_comment_writes.sql"},
		{name: "012_editor_writes.sql", src: "services/database/sql/012_editor_writes.sql"},
		{name: "013_home_games.sql", src: "services/database/sql/013_home_games.sql"},
		{name: "014_home_championships.sql", src: "services/database/sql/014_home_championships.sql"},
		{name: "015_home_performance.sql", src: "services/database/sql/015_home_performance.sql"},
		{name: "016_matches_performance.sql", src: "services/database/sql/016_matches_performance.sql"},
		{name: "017_game_countries.sql", src: "services/database/sql/017_game_countries.sql"},
		{name: "018_route_performance.sql", src: "services/database/sql/018_route_performance.sql"},
		{name: "019_normalized_game_flags.sql", src: "services/database/sql/019_normalized_game_flags.sql"},
		{name: "020_home_reference_order.sql", src: "services/database/sql/020_home_reference_order.sql"},
		{name: "021_home_highlights.sql", src: "services/database/sql/021_home_highlights.sql"},
		{name: "022_recent_championships.sql", src: "services/database/sql/022_recent_championships.sql"},
		{name: "023_search_collation.sql", src: "services/database/sql/023_search_collation.sql"},
		{name: "024_team_directory.sql", src: "services/database/sql/024_team_directory.sql"},
		{name: "025_search_letter_equivalences.sql", src: "services/database/sql/025_search_letter_equivalences.sql"},
		{name: "026_team_geography.sql", src: "services/database/sql/026_team_geography.sql"},
		{name: "027_team_directory_type.sql", src: "services/database/sql/027_team_directory_type.sql"},
		{name: "028_team_profiles.sql", src: "services/database/sql/028_team_profiles.sql"},
		{name: "029_team_enrichment.sql", src: "services/database/sql/029_team_enrichment.sql"},
		{name: "030_campaign_read.sql", src: "services/database/sql/030_campaign_read.sql"},
		{name: "031_readable_addresses.sql", src: "services/database/sql/031_readable_addresses.sql"},
		{name: "032_archive_compatibility.sql", src: "services/database/sql/032_archive_compatibility.sql"},
		{name: "034_idempotent_odds_capture.sql", src: "services/database/sql/034_idempotent_odds_capture.sql"},
		{name: "035_read_parity.sql", src: "services/database/sql/035_read_parity.sql"},
		{name: "036_editing_parity.sql", src: "services/database/sql/036_editing_parity.sql"},
		{name: "037_competition_admin.sql", src: "services/database/sql/037_competition_admin.sql"},
		{name: "038_match_context.sql", src: "services/database/sql/038_match_context.sql"},
		{name: "039_match_probability.sql", src: "services/database/sql/039_match_probability.sql"},
		{name: "040_community.sql", src: "services/database/sql/040_community.sql"},
		{name: "041_native_media.sql", src: "services/database/sql/041_native_media.sql"},
		{name: "042_team_odds_progress.sql", src: "services/database/sql/042_team_odds_progress.sql"},
		{name: "043_queued_odds_refresh.sql", src: "services/database/sql/043_queued_odds_refresh.sql"},
		{name: "044_heavy_reads.sql", src: "services/database/sql/044_heavy_reads.sql"},
		{name: "045_drain_feed.sql", src: "services/database/sql/045_drain_feed.sql"},
		{name: "046_team_projection_turn.sql", src: "services/database/sql/046_team_projection_turn.sql"},
		{name: "047_home_games_at_read.sql", src: "services/database/sql/047_home_games_at_read.sql"},
		{name: "048_matches_start.sql", src: "services/database/sql/048_matches_start.sql"},
		{name: "049_match_rating_history_bound.sql", src: "services/database/sql/049_match_rating_history_bound.sql"},
		{name: "050_home_feed_relationships.sql", src: "services/database/sql/050_home_feed_relationships.sql"},
		{name: "051_home_feed_relationship_names.sql", src: "services/database/sql/051_home_feed_relationship_names.sql"},
		{name: "052_sofascore_sync.sql", src: "services/database/sql/052_sofascore_sync.sql"},
		{name: "053_sofascore_apply.sql", src: "services/database/sql/053_sofascore_apply.sql"},
		{name: "054_fixture_availability.sql", src: "services/database/sql/054_fixture_availability.sql"},
		{name: "055_sofa_seats.sql", src: "services/database/sql/055_sofa_seats.sql"},
		{name: "062_player_directory_read.sql", src: "services/database/sql/062_player_directory_read.sql"},
		{name: "066_user_directory_read.sql", src: "services/database/sql/066_user_directory_read.sql"},
		{name: "067_zone_chance_outside.sql", src: "services/database/sql/067_zone_chance_outside.sql"},
		// Large archive fixtures are copied at build, never expanded through CUE.
		{name: "900_seed.sql", src: "services/database/sql/900_seed.sql"},
	]
	// Initdb serves fresh volumes; the ledger carries this same additive SQL
	// into existing volumes before readers and pipelines start. The guarded
	// columns also allow a fresh generated baseline to run the upgrade.
	state: migrations: "013_home_games":                   {operations: [{sql: {up: _homeGamesUpgrade, onComplete: true}}]}
	state: migrations: "20261108_sofa_request":            _sofaRequestApplied
	state: migrations: "20261108_sofa_tick":               _sofaTickApplied
	state: migrations: "20261108_substitution":            _substitutionApplied
	state: migrations: "20261113_sofa_request_job_keys":   {operations: [{sql: {up: _sofaRequestJobKeysSql, onComplete: true}}]}
	state: migrations: "20261113_sofa_request_once":       {operations: [{sql: {up: _sofaRequestOnceSql, onComplete: true}}]}
	state: migrations: "20261114_rule_argument_engines":   {operations: [{sql: {up: _ruleArgumentEngines, onComplete: true}}]}
	state: migrations: "20261116_signed_in_by_acr":        {operations: [{sql: {up: _signedInByAcr, onComplete: true}}]}
	state: migrations: "20261120_transition_engines":      {operations: [{sql: {up: _transitionEngines, onComplete: true}}]}
	state: migrations: "20261126_z_engine_ses":            {operations: [{sql: {up: _engineSes, onComplete: true}}]}
	state: migrations: "20261121_after_timers":            {operations: [{sql: {up: _afterTimers, onComplete: true}}]}
	state: migrations: "20261130_ses_engines":             {operations: [{sql: {up: _sesEngines, onComplete: true}}]}
	state: migrations: "20261209_cached_engines":               {operations: [{sql: {up: _cachedEngines, onComplete: true}}]}
	state: migrations: "20261121_sofa_request_seeds":           {operations: [{sql: {up: _sofaRequestSeeds, onComplete: true}}]}
	state: migrations: "20261218_sofa_request_end_invocation":  {operations: [{sql: {up: _sofaRequestEndInvocation, onComplete: true}}]}
	state: migrations: "014_home_championships":           {operations: [{sql: {up: _homeChampionshipsUpgrade, onComplete: true}}]}
	state: migrations: "015_home_performance":             {operations: [{sql: {up: _homePerformanceUpgrade, onComplete: true}}]}
	state: migrations: "016_matches_performance":          {operations: [{sql: {up: _matchesPerformanceUpgrade, onComplete: true}}]}
	state: migrations: "017_game_countries":               {operations: [{sql: {up: _gameCountriesUpgrade, onComplete: true}}]}
	state: migrations: "018_route_performance":            {operations: [{sql: {up: _routePerformanceUpgrade, onComplete: true}}]}
	state: migrations: "019_normalized_game_flags":        {operations: [{sql: {up: _normalizedGameFlagsUpgrade, onComplete: true}}]}
	state: migrations: "020_home_reference_order":         {operations: [{sql: {up: _homeReferenceUpgrade, onComplete: true}}]}
	state: migrations: "021_home_highlights":              {operations: [{sql: {up: _homeHighlightsUpgrade, onComplete: true}}]}
	state: migrations: "022_recent_championships":         {operations: [{sql: {up: _recentChampionshipsUpgrade, onComplete: true}}]}
	state: migrations: "023_search_collation":             {operations: [{sql: {up: _searchCollationUpgrade, onComplete: true}}]}
	state: migrations: "024_team_directory":               {operations: [{sql: {up: _teamDirectoryUpgrade, onComplete: true}}]}
	state: migrations: "025_search_letter_equivalences":   {operations: [{sql: {up: _extendedSearchCollationUpgrade, onComplete: true}}]}
	state: migrations: "026_team_geography":               {operations: [{sql: {up: _teamGeographyUpgrade, onComplete: true}}]}
	state: migrations: "027_team_directory_type":          {operations: [{sql: {up: _teamTypeUpgrade, onComplete: true}}]}
	state: migrations: "029_team_enrichment":              {operations: [{sql: {up: _teamEnrichmentUpgrade, onComplete: true}}]}
	state: migrations: "028_team_profiles":                {operations: [{sql: {up: _teamProfilesUpgrade, onComplete: true}}]}
	state: migrations: "030_campaign_read":                {operations: [{sql: {up: _campaignReadUpgrade, onComplete: true}}]}
	state: migrations: "032_archive_compatibility":        {operations: [{sql: {up: _archiveCompatibilityUpgrade, onComplete: true}}]}
	state: migrations: "033_cdc_outputs":                  {operations: [{sql: {up: _cdcOutputsSql, onComplete: true}}]}
	state: migrations: "048_matches_start":                {operations: [{sql: {up: _matchesStartUpgrade, onComplete: true}}]}
	state: migrations: "047_home_games_at_read":           {operations: [{sql: {up: _homeGamesAtReadUpgrade, onComplete: true}}]}
	state: migrations: "050_home_feed_relationships":      {operations: [{sql: {up: _homeFeedRelationshipsUpgrade, onComplete: true}}]}
	state: migrations: "051_home_feed_relationship_names": {operations: [{sql: {up: _homeFeedRelationshipNamesUpgrade, onComplete: true}}]}
	state: migrations: "035_read_parity":                  {operations: [{sql: {up: _readParityUpgrade, onComplete: true}}]}
	state: migrations: "048_archive_availability":         {operations: [{sql: {up: _archiveAvailabilityUpgrade, onComplete: true}}]}
	state: migrations: "034_idempotent_odds_capture":      {operations: [{sql: {up: _oddsCaptureSql, onComplete: true}}]}
	state: migrations: "031_readable_addresses":           {operations: [{sql: {up: _readableAddressesUpgrade, onComplete: true}}]}
	state: migrations: "20261202_anon_public_select":      {operations: [{sql: {up: _anonPublicSelectSql, onComplete: true}}]}
	// The numeric stage (ir decision-chances).
	// The chances read each game's power from team_rating, so they rerun
	// whenever the ratings change.
	capabilities: hatches: risingwave_sql: {
		kind: "sql"
		files: [
			"duckstream/team_ratings.sql", "duckstream/player_ratings.sql",
			"duckstream/odds_history.sql", "duckstream/odds_history/result_requests.sql", "duckstream/team_ratings/result_publication.sql",
			"duckstream/chances.sql", "duckstream/cards.sql", "duckstream/player_stats.sql", "duckstream/standings.sql",
			for name in ["groups", "members", "form", "zones"] {"duckstream/standings/result_\(name).sql"},
			for name in ["game_card", "team_game"] {"duckstream/cards/result_\(name).sql"},
			"duckstream/player_stats/result_player_stat.sql",
			for name in ["games", "teams"] {"duckstream/team_ratings/result_\(name).sql"},
			for name in ["games", "cutoff", "teams", "players", "team_ratings", "appearances", "goals"] {"duckstream/player_ratings/result_\(name).sql"},
			for name in ["groups", "members", "games", "zones"] {"duckstream/chances/result_\(name).sql"},
		]
		note: "Pinned DuckDB compilation and RisingWave equivalence tests validate these SQL dialects instead of PostgreSQL-only Squawk"
	}

	state: duckstreams: "team-ratings": {
		name:       "team-ratings"
		ir:         "team-ratings"
		backend:    "compute"
		src:        "computations/team_ratings.js"
		risingwave: "duckstream/team_ratings.risingwave.json"
		steps:      "duckstream/bounded-team-ratings.ts"
		endowments: ["TextEncoder"]
		sources: football: {entities: ["Championship", "Phase", "Game", "Team", "RatingRequest"], read: "snapshot"}
		sinks: {
			teams: {entity: "TeamRating", write: "replace", version: "latest", transaction: "team-ratings"}
		}
		wasm: ["computations/golaberto-odds.wasm"]
		queryTypes: {
			teams: [{name: "id", type: "uuid"}]
		}
	}
	state: duckstreams: "player-ratings": {
		name:       "player-ratings"
		ir:         "player-ratings"
		backend:    "compute"
		src:        "computations/player_ratings.js"
		risingwave: "duckstream/player_ratings.risingwave.json"
		steps:      "duckstream/bounded-player-ratings.ts"
		endowments: ["TextEncoder"]
		sources: football: {entities: ["Championship", "Phase", "Game", "Team", "TeamRating", "Player", "PlayerGame", "Goal"], read: "snapshot"}
		sinks: {
			players: {entity: "PlayerRating", write: "replace", version: "latest", transaction: "player-ratings"}
		}
		wasm: ["computations/golaberto-odds.wasm"]
		queryTypes: {
			teams:   [{name: "id", type: "uuid"}]
			players: [{name: "id", type: "uuid"}]
		}
	}
	state: duckstreams: chances: {
		name:       "chances"
		ir:         "chances"
		backend:    "compute"
		src:        "computations/chances.js"
		risingwave: "duckstream/chances.risingwave.json"
		steps:      "duckstream/bounded-chances.ts"
		endowments: ["TextEncoder"]
		sources: football: {entities: ["Championship", "Phase", "Group", "TeamGroup", "Zone", "Team", "Game", "TeamRating", "Standing"], read: "snapshot"}
		sinks: {
			teams:     {entity: "TeamChance", write: "replace", version: "latest", transaction: "chances"}
			zones:     {entity: "ZoneChance", write: "replace", version: "latest", transaction: "chances"}
			positions: {entity: "PositionChance", write: "replace", version: "latest", transaction: "chances"}
			games:     {entity: "GameImportance", write: "replace", version: "latest", transaction: "chances"}
		}
		wasm: ["computations/golaberto-odds.wasm"]
	}
	state: duckstreams: "game-cards": {
		name:       "game-cards"
		ir:         "game-cards"
		backend:    "compute"
		src:        "computations/cards.js"
		risingwave: "duckstream/cards.risingwave.json"
		steps:      "duckstream/bounded-cards.ts"
		endowments: ["TextEncoder"]
		sources: football: {entities: ["Game", "Team", "Phase", "Championship", "Stadium", "Referee"], read: "snapshot"}
		sinks: {
			cards: {entity: "GameCard", write: "replace", version: "latest", transaction: "game-cards"}
			teams: {entity: "TeamGame", write: "replace", version: "latest", transaction: "game-cards"}
		}
	}
	state: duckstreams: "player-stats": {
		name:       "player-stats"
		ir:         "player-stats"
		backend:    "compute"
		src:        "computations/player_stats.js"
		risingwave: "duckstream/player_stats.risingwave.json"
		steps:      "duckstream/bounded-player-stats.ts"
		endowments: ["TextEncoder"]
		sources: football: {entities: ["PlayerGame", "Goal", "Player", "Game", "Phase", "Championship", "Team"], read: "snapshot"}
		sinks: stats: {
			entity:      "PlayerStat"
			write:       "replace"
			version:     "latest"
			transaction: "player-stats"
			columns: ["id", "championship_id", "team_id", "player_id", "player_name", "position", "played", "started", "came_on", "bench",
				"minutes", "goals", "penalties", "own_goals", "yellow", "red", "championship_name", "team_name"]
		}
	}
	state: pipelines: rounds: {
		raw:   true
		note:  "Authored recounts upsert the current and next round per phase or delete empty phases; retries reread current games."
		from:  "Game"
		to:    "PhaseRound"
		group: "golaberto-rounds"
	}

	surface: handlers: {
		"player-csv-seed":      {ir: "handler-player-csv-seed", of: "jogador", src: "shell/handlers/player-csv-seed.js", note: "Persist the statistics page context before collecting its bounded export."}
		"player-csv-fold":      {ir: "handler-player-csv-fold", of: "jogador", src: "shell/handlers/player-csv-fold.js", note: "Collect only the current statistics page for CSV export."}
		"archive-round":        {ir: "handler-archive-round", of: "arquivo", src: "shell/handlers/archive-round.js", note: "A positive whole round number narrows the archive; clearing restores every round."}
		"archive-week":         {ir: "handler-archive-week", of: "arquivo", src: "shell/handlers/archive-week.js", note: "A selected calendar date names its ISO Monday; clearing restores every week."}
		"parity-minutes":       {ir: "handler-parity-minutes", of: "jogador", src: "shell/handlers/parity-minutes.js", note: "a non-negative whole-minute threshold resets the bounded statistics page"}
		"team-rating-series":   {ir: "handler-team-rating-series", of: "equipe", src: "shell/handlers/team-rating-series.js", note: "Store the rating page row on first paint and keep the selected period's series beside its date range."}
		"team-chart-seed":      {ir: "handler-team-chart-seed", of: "equipe-campeonato", src: "shell/handlers/team-chart-seed.js", note: "initialize one typed tab chart row from its explicit fallback"}
		"chart-compare":        {ir: "handler-chart-compare", of: "equipe-campeonato", src: "shell/handlers/chart-compare.js", note: "typed chart control retains existing state for unrelated gestures"}
		"chart-position-bound": {ir: "handler-chart-position-bound", of: "equipe-campeonato", src: "shell/handlers/chart-position-bound.js", note: "a row-owned final-position control yields an empty or bounded positive whole position"}
		"team-chart-fold":      {ir: "handler-team-chart-fold", of: "equipe-campeonato", src: "shell/handlers/team-chart-fold.js", note: "bounded source rows become a pure chart payload, with comparison and accessible source tables"}
		"geography-selection":  {ir: "handler-geography-selection", of: "equipes", src: "shell/handlers/geography-selection.js", note: "a cleared dropdown selects the whole scope using the wildcard sentinel"}
		"country-option":       {ir: "handler-country-option", of: "equipes", src: "shell/handlers/country-option.js", note: "a row click selects a current fixed country and resets the directory page while preserving other filters"}
		"search-key":           {ir: "handler-search-key", of: "campeonatos", src: "shell/handlers/search-key.js", note: "fold dotless i and thorn in bounded search predicates while preserving typed input"}
		"page-value":           {ir: "handler-page-value", of: "campeonatos", src: "shell/handlers/page-value.js", note: "a forty-row page changes its offset, next-page probe and displayed page together; previous never passes page one"}
		"blank-null":           {ir: "handler-blank-null", of: "editar", src: "shell/handlers/blank-null.js", note: "an unset optional choice clears the game's reference rather than pointing it at an empty string"}
		"count-or-null":        {ir: "handler-count-or-null", of: "editar", src: "shell/handlers/count-or-null.js", note: "a typed score, minute or crowd as the integer the game stores; a cleared box is an unknown count"}
		"both-scored":          {ir: "handler-both-scored", of: "editar", src: "shell/handlers/both-scored.js", note: "a game is played exactly when both sides have a score; a score typed decides it"}
		"row-id":               {ir: "handler-row-id", of: "editar", src: "shell/handlers/row-id.js", note: "the guard that lets a click remove a goal only when it names one"}
	}
	surface: screens: {
		"arquivo":              {title: "Game archive", keep: 0, strip: false, markup: _archiveMarkup, forms: [], states: ["loading", "populated", "gone", "populated-dark"], paths: {"read": {"states": ["loading", "populated"], "accepts": ["accept-games-results"]}, "empty": {"states": ["loading", "gone"], "accepts": ["accept-games-results"]}, "night": {"states": ["populated", "populated-dark"], "accepts": ["accept-dark"]}}, files: {renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"], shared: ["shell/shared/chrome.css", "shell/shared/games.css", "shell/shared/team.css"]}}
		"arquivo-campeonato":   {title: "Championship archive", keep: 0, strip: false, markup: _championshipArchiveMarkup, forms: [], states: ["loading", "populated", "gone", "populated-dark"], paths: {"read": {"states": ["loading", "populated"], "accepts": ["accept-games-results"]}, "empty": {"states": ["loading", "gone"], "accepts": ["accept-games-results"]}, "night": {"states": ["populated", "populated-dark"], "accepts": ["accept-dark"]}}, files: {renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"], shared: ["shell/shared/chrome.css", "shell/shared/games.css", "shell/shared/team.css"]}}
		"publico":              {title: "Attendance", keep: 0, strip: false, markup: _attendanceMarkup, forms: [], states: ["loading", "populated", "gone", "populated-dark"], paths: {"read": {"states": ["loading", "populated"], "accepts": ["accept-games-results"]}, "empty": {"states": ["loading", "gone"], "accepts": ["accept-games-results"]}, "night": {"states": ["populated", "populated-dark"], "accepts": ["accept-dark"]}}, files: {renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"], shared: ["shell/shared/chrome.css", "shell/shared/games.css", "shell/shared/team.css"]}}
		"campeonato-jogadores": {title: "Championship players", keep: 0, strip: false, markup: _championshipPlayersMarkup, forms: [], states: ["loading", "populated", "gone", "populated-dark"], paths: {"read": {"states": ["loading", "populated"], "accepts": ["accept-player-page", "accept-player-stats"]}, "missing": {"states": ["loading", "gone"], "accepts": ["accept-team-gone"]}, "night": {"states": ["populated", "populated-dark"], "accepts": ["accept-dark"]}}, files: {renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js", "shell/renderers/player-csv.js", "shell/renderers/player-rate-per90.js", "shell/renderers/player-position.js", "shell/renderers/player-event-label.js"], shared: ["shell/shared/chrome.css", "shell/shared/catalog.css", "shell/shared/games.css", "shell/shared/team.css"]}}
		"jogador-campeonato":   {title: "Player season", keep: 0, strip: false, markup: _scopedPlayerMarkup, forms: [], states: ["loading", "populated", "gone", "populated-dark"], paths: {"read": {"states": ["loading", "populated"], "accepts": ["accept-player-page", "accept-player-stats"]}, "missing": {"states": ["loading", "gone"], "accepts": ["accept-team-gone"]}, "night": {"states": ["populated", "populated-dark"], "accepts": ["accept-dark"]}}, files: {renderers: ["shell/renderers/appearance-off.js", "shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js", "shell/renderers/player-csv.js", "shell/renderers/player-rate-per90.js", "shell/renderers/player-position.js", "shell/renderers/player-event-label.js"], shared: ["shell/shared/chrome.css", "shell/shared/catalog.css", "shell/shared/games.css", "shell/shared/team.css"]}}
		principal: {
			title: "Principal"

			label:  "nav_home"
			markup: _principalMarkup
			forms:  []
			states: ["loading", "populated", "no-games", "populated-dark"]
			paths: {
				arrive: {states: ["loading", "populated"], accepts: ["accept-home-levels", "accept-home-featured", "accept-home-games"]}
				quiet:  {states: ["populated", "no-games", "populated"], accepts: ["accept-home-games"]}
				night:  {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/weekday.js", "shell/renderers/geography-label.js", "shell/renderers/position-odds.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css"]
		}
		campeonatos: {
			title: "Campeonatos"

			// Rebuilt on every visit: the search a reader comes back to is the
			// tab's row, not a held page (ir decision-catalog-tab).
			keep:   0
			label:  "nav_championships"
			markup: _campeonatosMarkup
			forms:  []
			states: ["loading", "populated", "filtered", "no-match", "populated-dark"]
			paths: {
				browse: {states: ["loading", "populated"], accepts: ["accept-catalog"]}
				search: {states: ["populated", "filtered", "no-match", "populated"], accepts: ["accept-catalog-search"]}
				night:  {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/catalog.css"]
		}
		jogos: {
			title: "Jogos"

			label:  "nav_games"
			markup: _jogosMarkup
			forms:  []
			states: ["loading", "populated", "results", "populated-dark"]
			paths: {
				browse: {states: ["loading", "populated"], accepts: ["accept-games-upcoming"]}
				switch: {states: ["populated", "results", "populated"], accepts: ["accept-games-results"]}
				night:  {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/weekday.js", "shell/renderers/geography-label.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css"]
		}
		jogo: {
			title: "Jogo"

			strip:  false
			keep:   3
			markup: _jogoMarkup
			forms:  []
			states: ["loading", "populated", "scheduled", "gone", "sending", "refused", "populated-dark", "validation-error", "network-error", "form-submit", "success"]
			paths: {
				delete_comment: {states: ["populated", "form-submit", "success", "populated"], accepts: ["accept-community-ownership"]}
				delete_refused: {states: ["populated", "form-submit", "validation-error"], accepts: ["accept-community-ownership"]}
				read:           {states: ["loading", "populated"], accepts: ["accept-game-page", "accept-game-venue"]}
				comment:        {states: ["populated", "sending", "populated"], accepts: ["accept-comment"]}
				refused:        {states: ["populated", "sending", "refused"], accepts: ["accept-comment-refused"]}
				sign_in:        {states: ["populated", "populated"], accepts: ["accept-sign-in"]}
				ahead:          {states: ["loading", "scheduled"], accepts: ["accept-game-page"]}
				missing:        {states: ["loading", "gone"], accepts: ["accept-game-gone"]}
				night:          {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/appearance-off.js", "shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js", "shell/renderers/match-context-map.js", "shell/renderers/match-probability.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css", "shell/shared/team.css", "shell/shared/match-context.css", "shell/shared/match-probability.css", "shell/shared/editing.css", "shell/shared/community.css"]
		}
		chances: {
			title: "Chances"

			strip:  false
			keep:   3
			markup: _chancesMarkup
			forms:  []
			states: ["loading", "populated", "gone", "populated-dark"]
			paths: {
				read:    {states: ["loading", "populated"], accepts: ["accept-chances"]}
				missing: {states: ["loading", "gone"], accepts: ["accept-chances"]}
				night:   {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/zone-positions.js", "shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js", "shell/renderers/position-odds.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css"]
		}
		editar: {
			title: "Editar jogo"

			access: "private"

			strip:  false
			keep:   0
			markup: _editarMarkup
			forms:  []
			states: ["loading", "populated", "saving", "refused", "gone", "populated-dark"]
			paths: {
				edit:    {states: ["loading", "populated", "saving", "populated"], accepts: ["accept-edit-game"]}
				refused: {states: ["populated", "saving", "refused"], accepts: ["accept-edit-refused"]}
				missing: {states: ["loading", "gone"], accepts: ["accept-game-gone"]}
				night:   {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css"]
		}
		equipes: {
			title: "Equipes"

			// Rebuilt on every visit, as the catalogue is (ir
			// decision-catalog-tab).
			keep:   0
			label:  "nav_teams"
			markup: _equipesMarkup
			forms:  []
			states: ["loading", "populated", "filtered", "no-match", "populated-dark"]
			paths: {
				browse: {states: ["loading", "populated"], accepts: ["accept-teams"]}
				search: {states: ["populated", "filtered", "no-match", "populated"], accepts: ["accept-teams"]}
				night:  {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/catalog.css"]
		}
		"jogadores": {title: "Players", keep: 0, label: "players_title", markup: _playerDirectoryMarkup, forms: [], states: ["loading", "populated", "gone", "populated-dark"], paths: {"read": {"states": ["loading", "populated"], "accepts": ["accept-player-page", "accept-player-stats"]}, "missing": {"states": ["loading", "gone"], "accepts": ["accept-team-gone"]}, "night": {"states": ["populated", "populated-dark"], "accepts": ["accept-dark"]}}, files: {renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js", "shell/renderers/player-csv.js", "shell/renderers/player-rate-per90.js", "shell/renderers/player-position.js", "shell/renderers/player-event-label.js"], shared: ["shell/shared/chrome.css", "shell/shared/catalog.css", "shell/shared/games.css", "shell/shared/team.css"]}}
		estadios: {
			title: "Estádios"

			keep:   0
			label:  "nav_stadiums"
			markup: _estadiosMarkup
			forms:  []
			states: ["loading", "populated", "filtered", "no-match", "populated-dark"]
			paths: {
				browse: {states: ["loading", "populated"], accepts: ["accept-venues"]}
				search: {states: ["populated", "filtered", "no-match", "populated"], accepts: ["accept-venues"]}
				night:  {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/catalog.css"]
		}
		estadio: {
			title: "Estádio"

			strip:  false
			keep:   3
			markup: _estadioMarkup
			forms:  []
			states: ["loading", "populated", "gone", "populated-dark"]
			paths: {
				read:    {states: ["loading", "populated"], accepts: ["accept-stadium-page"]}
				missing: {states: ["loading", "gone"], accepts: ["accept-venue-gone"]}
				night:   {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css"]
		}
		arbitros: {
			title: "Árbitros"

			keep:   0
			label:  "nav_referees"
			markup: _arbitrosMarkup
			forms:  []
			states: ["loading", "populated", "filtered", "no-match", "populated-dark"]
			paths: {
				browse: {states: ["loading", "populated"], accepts: ["accept-venues"]}
				search: {states: ["populated", "filtered", "no-match", "populated"], accepts: ["accept-venues"]}
				night:  {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/catalog.css"]
		}
		arbitro: {
			title: "Árbitro"

			strip:  false
			keep:   3
			markup: _arbitroMarkup
			forms:  []
			states: ["loading", "populated", "gone", "populated-dark"]
			paths: {
				read:    {states: ["loading", "populated"], accepts: ["accept-referee-page"]}
				missing: {states: ["loading", "gone"], accepts: ["accept-venue-gone"]}
				night:   {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css"]
		}
		equipe: {
			streamMutationPrefix: true
			title:                "Equipe"

			strip:  false
			keep:   3
			markup: _equipeMarkup
			forms:  []
			states: ["loading", "populated", "gone", "populated-dark", "validation-error", "network-error", "form-submit", "success"]
			paths: {
				delete_comment: {states: ["populated", "form-submit", "success", "populated"], accepts: ["accept-community-ownership"]}
				delete_refused: {states: ["populated", "form-submit", "validation-error"], accepts: ["accept-community-ownership"]}
				read:           {states: ["loading", "populated"], accepts: ["accept-team-page"]}
				missing:        {states: ["loading", "gone"], accepts: ["accept-team-gone"]}
				night:          {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js", "shell/renderers/team-chart.js", "shell/renderers/team-location.js", "shell/renderers/media-image.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css", "shell/shared/team.css", "shell/shared/editing.css", "shell/shared/community.css"]
		}
		"equipe-campeonato": {
			title: "Equipe no campeonato"

			strip:  false
			keep:   3
			markup: _equipe_campeonatoMarkup
			forms:  []
			states: ["loading", "populated", "empty", "populated-dark"]
			paths: {
				read:    {states: ["loading", "populated"], accepts: ["accept-team-championship-page", "accept-player-stats", "accept-chances"]}
				missing: {states: ["loading", "empty"], accepts: ["accept-team-championship-gone"]}
				night:   {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js", "shell/renderers/team-chart.js", "shell/renderers/team-location.js", "shell/renderers/odds-progress.js", "shell/renderers/position-odds.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css", "shell/shared/team.css"]
		}
		jogador: {
			streamMutationPrefix: true
			title:                "Jogador"

			strip:  false
			keep:   3
			markup: _playerProfileMarkup
			forms:  []
			states: ["loading", "populated", "gone", "populated-dark"]
			paths: {
				read:    {states: ["loading", "populated"], accepts: ["accept-player-page", "accept-player-stats", "accept-player-stats-live"]}
				missing: {states: ["loading", "gone"], accepts: ["accept-team-gone"]}
				night:   {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/appearance-off.js", "shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js", "shell/renderers/player-csv.js", "shell/renderers/player-rate-per90.js", "shell/renderers/player-position.js", "shell/renderers/player-height.js", "shell/renderers/player-event-label.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css", "shell/shared/team.css"]
		}
		campeonato: {
			title: "Campeonato"

			strip:  false
			keep:   3
			markup: _campeonatoMarkup
			forms:  []
			states: ["loading", "populated", "no-groups", "gone", "populated-dark"]
			paths: {
				read:    {states: ["loading", "populated"], accepts: ["accept-championship-page", "accept-standings", "accept-team-match-preview"]}
				early:   {states: ["loading", "no-groups"], accepts: ["accept-championship-page"]}
				missing: {states: ["loading", "gone"], accepts: ["accept-championship-gone"]}
				night:   {states: ["populated", "populated-dark"], accepts: ["accept-dark"]}
			}
			files: renderers: ["shell/renderers/zone-positions.js", "shell/renderers/match-final-score.js", "shell/renderers/match-shootout.js", "shell/renderers/team-badge.js", "shell/renderers/country-flag.js", "shell/renderers/geography-label.js"]
			files: shared:    ["shell/shared/chrome.css", "shell/shared/games.css", "shell/shared/team.css"]
		}
	}

	meta: {
		name:        "golaberto"
		domain:      "golaberto.bonisoft3.com"
		description: "O banco de dados aberto do futebol — campeonatos, tabelas, jogos, gols e elencos, mantido pelos seus leitores."
		favicon:     "/shell/favicon.ico"
		// A shared championship or match is the app's whole reach: the card
		// names the page, the manifest installs it, and llms.txt tells a model
		// what the public archive holds.
		social:   {}
		manifest: true
		llms:     true
		i18n: {
			default: "pt-BR"
			// A bare language negotiates to its declared regional tag.
			locales: {
				"pt-BR": path: "pt-br"
				"es-AR": path: "es"
				"en-US": path: "en"
				// Then the other great football cultures of Europe.
				"it-IT": path: "it"
				"de-DE": path: "de"
				"fr-FR": path: "fr"
			}
			catalogues: _catalogues
		}
		ir: sha256: "25a5a02d5aa396d41d48c7b5489df04383e636934baf919d82853876a5723a32"
		targets: ["docker", "k8s", "gcp"]
		// The local stack on kind, whose gateway serves <name>.localhost.
		deployments: k8s: {target: "k8s", tier: "production", domain: "golaberto.localhost", name: "golaberto"}
		decisions: {
			"decision-team-page-split":           {}
			"decision-favicon":                   {}
			"decision-bounded-route-reads":       {}
			"decision-archive-images":            {}
			"decision-uuid-keys":                 {}
			"decision-points":                    {}
			"decision-generated-names":           {}
			"decision-zones":                     {}
			"decision-derived-joins":             {}
			"decision-score-whole":               {}
			"decision-game-day":                  {}
			"decision-sides":                     {}
			"decision-increments":                {}
			"decision-design-identity":           {}
			"decision-masthead":                  {}
			"decision-screen-range":              {}
			"decision-languages":                 {}
			"decision-machines":                  {}
			"decision-catalog-tab":               {}
			"decision-phases-stacked":            {}
			"decision-seed-archive":              {}
			"decision-standings-derived":         {}
			"decision-standings-boot":            {}
			"decision-head-to-head":              {}
			"decision-brasilia-time":             {}
			"decision-phase-round":               {}
			"decision-local-reads":               {}
			"decision-player-stats":              {}
			"decision-bench":                     {}
			"decision-comments":                  {}
			"decision-editing":                   {}
			"decision-chances":                   {}
			"decision-home":                      {}
			"decision-ratings":                   {}
			"decision-game-lists":                {}
			"decision-guest-reading":             {}
			"decision-hatches":                   {}
			"decision-competition-admin":         {}
			"decision-match-context":             {}
			"decision-match-probability-history": {}
			"decision-community-ownership":       {}
			"decision-native-media":              {}
		}
		tests: {
			"test-score-whole": {
				of:    "Game"
				says:  "a half-typed score is refused"
				given: {played: true, home_score: 2}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-played-game": {
				of:    "Game"
				says:  "a played game with both scores is kept as given"
				given: {played: true, home_score: 2, away_score: 1}
				when:  "create"
				then:  "output.home_score == 2 && output.away_score == 1"
			}
			"test-no-self-game": {
				of:    "Game"
				says:  "a team never plays itself"
				given: {home_id: "aaaaaaaa-0000-4000-8000-000000000001", away_id: "aaaaaaaa-0000-4000-8000-000000000001"}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-points-default": {
				of:    "Championship"
				says:  "a championship that states no points takes three, one and none"
				given: {name: "Campeonato Brasileiro", region_name: "Brasil", begins: "2026-01-28", ends: "2026-12-02"}
				when:  "create"
				then:  "output.point_win == 3 && output.point_draw == 1 && output.point_loss == 0"
			}
			"test-season-single": {
				of:    "Championship"
				says:  "a season inside one year reads as that year"
				given: {begins: "2026-01-28", ends: "2026-12-02"}
				when:  "create"
				then:  "output.season == \"2026\""
			}
			"test-season-span": {
				of:    "Championship"
				says:  "a season across two years reads as both"
				given: {begins: "2026-08-21", ends: "2027-05-30", region_name: "Inglaterra", name: "Premier League"}
				when:  "create"
				then:  "output.season == \"2026/2027\" && output.full_name == \"Inglaterra - Premier League 2026/2027\""
			}
			"test-half-score-unplayed": {
				of:    "Game"
				says:  "a score with one side is refused even on an unplayed game"
				given: {played: false, home_score: 2}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-unplayed-scored": {
				of:    "Game"
				says:  "an unplayed game carries no score"
				given: {played: false, home_score: 2, away_score: 1}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-unplayed-game": {
				of:    "Game"
				says:  "a game not yet played is kept with no score"
				given: {}
				when:  "create"
				then:  "output.played == false"
			}
			"test-aet-half": {
				of:    "Game"
				says:  "an extra-time score with one side is refused"
				given: {played: true, home_score: 1, away_score: 1, home_aet: 2}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-pen-half": {
				of:    "Game"
				says:  "a shoot-out with one side is refused"
				given: {played: true, home_score: 1, away_score: 1, home_pen: 4}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-aet-unplayed": {
				of:    "Game"
				says:  "extra time on an unplayed game is refused"
				given: {played: false, home_aet: 2, away_aet: 1}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-pen-unplayed": {
				of:    "Game"
				says:  "a shoot-out on an unplayed game is refused"
				given: {played: false, home_pen: 4, away_pen: 3}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-aet-pen-kept": {
				of:    "Game"
				says:  "a game decided after extra time and penalties keeps all three scores"
				given: {played: true, home_score: 1, away_score: 1, home_aet: 2, away_aet: 2, home_pen: 4, away_pen: 3}
				when:  "create"
				then:  "output.home_pen == 4"
			}
			"test-season-order": {
				of:    "Championship"
				says:  "a season that ends before it begins is refused"
				given: {begins: "2026-12-02", ends: "2026-01-28"}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-season-one-day": {
				of:    "Championship"
				says:  "a one-day tournament is a season"
				given: {begins: "2026-07-19", ends: "2026-07-19"}
				when:  "create"
				then:  "output.season == \"2026\""
			}
			"test-points-own": {
				of:    "Championship"
				says:  "a championship keeps the points it states"
				given: {point_win: 2}
				when:  "create"
				then:  "output.point_win == 2 && output.point_draw == 1"
			}
			"test-points-range": {
				of:    "Championship"
				says:  "points outside a single digit are refused"
				given: {point_win: 10}
				when:  "create"
				then:  "error.field == \"point_win\""
			}
			"test-position-kept": {
				of:    "Player"
				says:  "each of the eight positions, and none, is kept"
				given: {position: "am"}
				when:  "create"
				then:  "output.position == input.position"
			}
			"test-zone-order": {
				of:    "Zone"
				says:  "a zone whose last place is above its first is refused"
				given: {first: 17, last: 4}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-goal-kind": {
				of:    "Goal"
				says:  "a goal is not both a penalty and an own goal"
				given: {penalty: true, own_goal: true}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-sort-upstream": {
				of:    "Phase"
				says:  "upstream's own ladder is kept"
				given: {sort: "pt,w,gd,gf,gp,g_away,name"}
				when:  "create"
				then:  "output.sort == input.sort"
			}
			"test-sort-default": {
				of:    "Phase"
				says:  "a phase that states no ladder takes upstream's"
				given: {name: "Mata-mata"}
				when:  "create"
				then:  "output.sort == \"pt,w,gd,gf,gp,g_away,name\""
			}
			"test-sort-unknown": {
				of:    "Phase"
				says:  "a key outside the vocabulary is refused"
				given: {sort: "pt,xx"}
				when:  "create"
				then:  "error.field == \"sort\""
			}
			"test-side": {
				of:    "Goal"
				says:  "a goal counts for home or away and nothing else"
				given: {side: "visitor"}
				when:  "create"
				then:  "error.field == \"side\""
			}
			"test-home-featured": {
				of:    "principal"
				says:  "the front page retains the featured 2026 Brasileirão: its top six, Flamengo first, below the game feeds"
				given: {featured: "Campeonato Brasileiro 2026"}
				when:  "open"
				then:  "output.top[0].team == \"Flamengo-RJ\" && output.top.size() == 6"
			}
			"test-home-games": {
				of:    "principal"
				says:  "upcoming fixtures and recent results lead the home page in server rank order under shared dates with localized weekdays and phase headings, emphasize the selected important games and open their details"
				given: {upcoming: true, recent: true}
				when:  "arrive"
				then:  "output.upcoming.size() > 0 && output.recent.size() > 0"
			}
			"test-home-levels": {
				of:    "principal"
				says:  "the front page lists national, continental, then world championships, with all eligible tournaments ordered by descending geometric team strength within each region"
				given: {}
				when:  "view"
				then:  "output.matches_projection == true"
			}
			"test-catalog-category": {
				of:    "campeonatos"
				says:  "the catalogue lists every championship with its category, professional by default"
				given: {}
				when:  "view"
				then:  "output.rows.size() == 13 && output.category[\"Brasil - Campeonato Brasileiro 2026\"] == \"Profissional\""
			}
			"test-catalog-search": {
				of:    "campeonatos"
				says:  "part of a name narrows the catalogue"
				given: {q: "libertadores"}
				when:  "type"
				then:  "output.rows == [\"América do Sul - Copa Libertadores 2026\"]"
			}
			"test-catalog-no-match": {
				of:    "campeonatos"
				says:  "a search that matches nothing says so"
				given: {q: "xyzzy"}
				when:  "type"
				then:  "output.empty == \"Nenhum campeonato com esse nome nesta esfera.\""
			}
			"test-catalog-kept": {
				of:    "campeonatos"
				says:  "what was typed survives a trip to a championship and back"
				given: {q: "brasileiro"}
				when:  "return"
				then:  "output.q == \"brasileiro\""
			}
			"test-championship-structure": {
				of:    "campeonato"
				says:  "a championship shows its phases, groups, teams and zones"
				given: {}
				when:  "view"
				then:  "output.phases == [\"Turno e Returno\"] && output.members.size() == 20"
			}
			"test-championship-no-groups": {
				of:    "campeonato"
				says:  "later phases come first and empty groups say so"
				given: {}
				when:  "view"
				then:  "output.phases == [\"Oitavas de Final\", \"Fase de Grupos\"]"
			}
			"test-championship-gone": {
				of:    "campeonato"
				says:  "an address naming no championship says so"
				given: {slug: "missing-address"}
				when:  "view"
				then:  "output.empty == \"Este campeonato não existe ou foi removido.\""
			}
			"test-languages": {
				of:    "campeonatos"
				says:  "every page reads in three languages at its own address"
				given: {}
				when:  "view"
				then:  "output.title[\"en-US\"] == \"Championships\""
			}
			"test-dark": {
				of:    "principal"
				says:  "the dark appearance resolves the dark tokens"
				given: {}
				when:  "view"
				then:  "output.column == \"rgb(35, 38, 15)\""
			}
			"test-screen-range": {
				of:    "principal"
				says:  "no page scrolls sideways from phone to desktop"
				given: {width: 390}
				when:  "view"
				then:  "output.scrollWidth <= output.clientWidth"
			}
			"test-standings-archive": {
				of:    "standings"
				says:  "the crawled 2026 Serie A recounts to the table golaberto.com.br shows"
				given: {games: 277}
				when:  "recount"
				then:  "output.size() == 20"
			}
			"test-standings-zones": {
				of:    "standings"
				says:  "a position takes the narrowest zone it falls in"
				given: {position: 1}
				when:  "recount"
				then:  "output[0].zone == \"champion\""
			}
			"test-standings-page": {
				of:    "campeonato"
				says:  "the championship page shows the recounted table"
				given: {}
				when:  "view"
				then:  "output.rows.size() == 20"
			}
			"test-standings-live": {
				of:    "standings"
				says:  "a result recorded after the fact moves the table with no reload"
				given: {home_score: 1, away_score: 0}
				when:  "update"
				then:  "output.points == input.points + 2"
			}
			"test-games-upcoming": {
				of:    "jogos"
				says:  "upcoming games share day and championship headings, with times ordered within each group"
				given: {}
				when:  "view"
				then:  "output.rows.size() > 0"
			}
			"test-games-results": {
				of:    "jogos"
				says:  "the results tab lists played games and is remembered"
				given: {}
				when:  "view"
				then:  "output.view == \"results\""
			}
			"test-games-pagination": {
				of:    "jogos"
				says:  "both match tabs page through the archive and remember their positions"
				given: {}
				when:  "next"
				then:  "output.page >= 2"
			}
			"test-games-timezone": {
				of:    "jogos"
				says:  "kickoff dates, times and grouping follow the reader's timezone"
				given: {}
				when:  "view"
				then:  "output.localized"
			}
			"test-game-page": {
				of:    "jogo"
				says:  "a game's page shows its score, facts, goals and line-ups"
				given: {}
				when:  "view"
				then:  "output.score == \"2x1\""
			}
			"test-game-gone": {
				of:    "jogo"
				says:  "an address naming no game says so"
				given: {}
				when:  "view"
				then:  "output.empty == \"Este jogo n\u00e3o existe ou foi removido.\""
			}
			"test-team-match-preview": {
				of:    "campeonato"
				says:  "standings preview the last played and next scheduled match for a team"
				given: {}
				when:  "view"
				then:  "output.preview.sections.size() == 2"
			}
			"test-bench-whole": {
				of:    "PlayerGame"
				says:  "a substitute never brought on has no minute off"
				given: {bench: true, on_minute: 0, off_minute: 90}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-bench-on": {
				of:    "PlayerGame"
				says:  "a substitute never brought on came on at nothing"
				given: {bench: true, on_minute: 10}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-appearance-live": {
				of:    "player-stats"
				says:  "an appearance removed after the fact moves the player's season with no reload"
				given: {played: 26}
				when:  "delete"
				then:  "output.played == input.played - 1"
			}
			"test-player-stats-archive": {
				of:    "player-stats"
				says:  "the crawled 2026 Serie A's players recount to the lines golaberto.com.br shows"
				given: {players: 885}
				when:  "recount"
				then:  "output.size() == 885"
			}
			"test-player-stats-live": {
				of:    "player-stats"
				says:  "a goal recorded after the fact moves the scorer's season with no reload"
				given: {minute: 90}
				when:  "create"
				then:  "output.goals == input.goals + 1"
			}
			"test-game-cards": {
				of:    "game-cards"
				says:  "every game's card carries its names, and each team's line its own result"
				given: {home_score: 2, away_score: 1}
				when:  "recount"
				then:  "output.lines.map(l, l.result) == [\"w\", \"l\"]"
			}
			"test-teams": {
				of:    "equipes"
				says:  "part of a name narrows the teams"
				given: {q: "athletico"}
				when:  "type"
				then:  "output.rows == [\"Athletico-PR\"]"
			}
			"test-team-page": {
				of:    "equipe"
				says:  "a team's profile shows its facts, current and past championships, and deduplicated current and past players"
				given: {}
				when:  "view"
				then:  "output.championships.size() > 0 && output.players.size() > 11"
			}
			"test-team-championship-page": {
				of:    "equipe-campeonato"
				says:  "one team in one championship shows only its fixtures, its group tables, roster and detailed probabilities"
				given: {}
				when:  "view"
				then:  "output.roster.size() > 11 && output.other_championship_rows == 0"
			}
			"test-team-championship-gone": {
				of:    "equipe-campeonato"
				says:  "a team and championship with no connection say so"
				given: {}
				when:  "view"
				then:  "output.empty == \"Esta equipe não está registrada neste campeonato.\""
			}
			"test-player-page": {
				of:    "jogador"
				says:  "a player's page shows their season and their games"
				given: {}
				when:  "view"
				then:  "output.goals == 18"
			}
			"test-team-gone": {
				of:    "equipe"
				says:  "an address naming no team says so"
				given: {slug: "missing-address"}
				when:  "view"
				then:  "output.empty == \"Esta equipe não existe ou foi removida.\""
			}
			"test-player-gone": {
				of:    "jogador"
				says:  "an address naming no player says so"
				given: {slug: "missing-address"}
				when:  "view"
				then:  "output.empty == \"Este jogador não existe ou foi removido.\""
			}
			"test-comment": {
				of:    "jogo"
				says:  "a signed-in reader's comment appears for every reader of the game"
				given: {body: "Que virada!"}
				when:  "post"
				then:  "output.comments[0].body == input.body"
			}
			"test-comment-refused": {
				of:    "jogo"
				says:  "a guest's comment is refused and what was typed is kept"
				given: {body: "Golaço!"}
				when:  "post"
				then:  "output.state == \"refused\" && output.body == input.body"
			}
			"test-edit-link": {
				of:    "jogo"
				says:  "an editor is offered the editor on a game's page, and a reader who is not is offered nothing"
				given: {editor: true}
				when:  "open"
				then:  "output.edit_link == input.editor"
			}
			"test-edit-game": {
				of:    "editar"
				says:  "an editor's correction of the score and the crowd reaches the game's page"
				given: {home_score: 3, attendance: 38000}
				when:  "save"
				then:  "output.home_score == input.home_score && output.attendance == input.attendance"
			}
			"test-edit-goal": {
				of:    "editar"
				says:  "a goal an editor adds and then removes moves the game's goals and the scorer's season each time"
				given: {goals: 2}
				when:  "add, remove"
				then:  "output.goals_after_add == input.goals + 1 && output.season_after_add == input.season + 1 && output.goals_after_remove == input.goals && output.season_after_remove == input.season"
			}
			"test-edit-refused": {
				of:    "editar"
				says:  "a non-editor's save and a goal with no scorer are refused with the reason, and the edits stay"
				given: {home_score: 7, goal_minute: 77}
				when:  "save, add goal"
				then:  "output.state == \"refused\" && output.refusal == input.reason && output.home_score == input.home_score && output.goal_minute == input.goal_minute"
			}
			"test-chances": {
				of:    "chances"
				says:  "the 2026 Série A's chances lead with Flamengo, near golaberto's own figure, and each team's positions sum to whole seasons"
				given: {group: "2026 Série A, Grupo Único"}
				when:  "open"
				then:  "output.leader == \"Flamengo-RJ\" && output.title >= 60.0 && output.title <= 90.0 && output.positions_sum >= 99.0 && output.positions_sum <= 101.0"
			}
			"test-chances-live": {
				of:    "chances"
				says:  "a result recorded for a game still to play moves the chances on a page left open, and undoing it brings them back"
				given: {before: "the leader's title chance"}
				when:  "record a result, then undo it"
				then:  "output.after != input.before && output.restored == input.before"
			}
			"test-chances-reach": {
				of:    "chances"
				says:  "in the 2026 Série A every chance that shows 0 says whether it can still happen, marked * when it can and unmarked when the points rule it out"
				given: {group: "2026 Série A, Grupo Único"}
				when:  "open"
				then:  "output.zeros_unsaid == 0 && output.impossible_mark == \"\" && output.reachable_mark == \"*\""
			}
			"test-team-rating": {
				of:    "equipe"
				says:  "a team's page shows its latest rating, a number from 0 to 100"
				given: {team: "Flamengo-RJ"}
				when:  "open"
				then:  "output.rating >= 0.0 && output.rating <= 100.0"
			}
			"test-game-importance": {
				of:    "jogo"
				says:  "a game still to play shows how much its result matters to each side"
				given: {game: "Flamengo's next home game"}
				when:  "open"
				then:  "output.importance.size() == 2"
			}
			"test-comment-empty": {
				of:    "Comment"
				says:  "a comment of blanks is refused"
				given: {body: "   "}
				when:  "create"
				then:  "error.kind == \"constraint\""
			}
			"test-sign-in": {
				of:    "jogo"
				says:  "a guest is offered the device, which makes the account there and keeps the guest's identity"
				given: {}
				when:  "view"
				then:  "output.strip.contains(\"Entrar\")"
			}
			"test-venue-home": {
				of:    "estadio"
				says:  "a team's ground shows the team and the games played there, under one name"
				given: {}
				when:  "view"
				then:  "output.teams.exists(t, t == \"São Paulo-SP\") && output.games.size() > 0"
			}
			"test-venues": {
				of:    "estadios"
				says:  "part of a name narrows the stadiums and the referees"
				given: {q: "pacaembu"}
				when:  "type"
				then:  "output.rows == [\"Pacaembu\"]"
			}
			"test-stadium-page": {
				of:    "estadio"
				says:  "a stadium's page lists the games played there, newest first"
				given: {}
				when:  "view"
				then:  "output.games.size() > 0"
			}
			"test-referee-page": {
				of:    "arbitro"
				says:  "a referee's page lists the games they refereed, newest first"
				given: {}
				when:  "view"
				then:  "output.games.size() > 0"
			}
			"test-game-venue": {
				of:    "jogo"
				says:  "a game's page names its stadium and its referee, each leading to their page"
				given: {}
				when:  "view"
				then:  "output.facts == [\"Pacaembu\", \"Cléber Wellington Abade\"]"
			}
			"test-venue-gone": {
				of:    "estadio"
				says:  "an address naming no stadium, or no referee, says so"
				given: {slug: "missing-address"}
				when:  "view"
				then:  "output.empty == \"Este estádio não existe ou foi removido.\""
			}
			"test-position": {
				of:    "Player"
				says:  "a position outside the eight is refused"
				given: {name: "Vinícius", position: "lw"}
				when:  "create"
				then:  "error.field == \"position\""
			}
		}
	}
}

cluster: (pronto.#DefaultCluster & {
	"code":          code
	conduitTemplate: _conduitTemplate
	statics: list.Concat([
		terminal.surface.statics,
		[for kind in ["svg", "ico"] {
			file:   "branding/favicon.\(kind)"
			target: "/srv/shell/favicon.\(kind)"
			watch:  true
		}],
	])
}).out
_appBoot: string @embed(file="boot.js", type=text)
terminal: (pronto.#DefaultTerminal & {"code": code, boot: _appBoot}).out
loop:     (pronto.#DefaultLoop & {"code": code, "cluster": cluster, "terminal": terminal}).out

build: (pronto.#DefaultBuild & {"code": code, "loop": loop, "cluster": cluster, "terminal": terminal}).out

// Multi-connection lock-order tests, CDC drains, readable addresses, airlock,
// and native media gateway checks run in the cluster's Postgres; pure single-session
// SQL tests run in PGlite (sql-battery), and pure media normalization runs standalone.
build: checks: "constraints": {
	priority: 1
	seeded:   false
	database: true
	srcs: list.Concat([for group in warm {list.Concat([[group.config, group.lock], group.entrypoints])}, [
		"tests/db.ts",
		"tests/sofascore-normalize.json",
		// The suites read upgrades by path, any of them.
		"services/database/sql/*.sql",
		"services/media/normalize.ts",
		"services/media/request.ts",
		"services/media/native-gateway.ts",
	]])
	warm: [
		{
			config: "tests/deno.json"
			lock:   "tests/deno.lock"
			entrypoints: [
				"tests/visual-ready.ts",
				"tests/db-locks.ts",
				"tests/readable-addresses.ts",
				"tests/drains.ts",
				"tests/sofascore-airlock.ts",
			]
		},
		{
			config:      "services/media/deno.json"
			lock:        "services/media/deno.lock"
			entrypoints: ["tests/native-media.ts"]
		},
	]
	// Background CDC writers start alongside the cluster, so concurrent lock checks
	// and WAL-committing suites run sequentially after visual readiness settles.
	cmds: [
		"deno run --config tests/deno.json --lock tests/deno.lock --frozen --allow-env --allow-net --allow-read --allow-sys tests/visual-ready.ts",
		"deno test --config tests/deno.json --lock tests/deno.lock --frozen --allow-env --allow-net --allow-read --allow-sys tests/db-locks.ts tests/readable-addresses.ts tests/drains.ts tests/sofascore-airlock.ts",
		"deno test --config services/media/deno.json --frozen --allow-read --allow-write --allow-env --allow-net --allow-ffi tests/native-media.ts",
	]
	note: "concurrent PG lock-order, request views, drains, airlock and native media graded in the cluster's Postgres"
}

loop: surface: checks: "media-normalize": {
	verb: "test"
	unit: {files: ["tests/media-normalize.ts"], seeded: false}
	cmds: [
		"mise exec -- deno test --config services/media/deno.json --lock services/media/deno.lock --frozen --allow-read --allow-env --allow-ffi tests/media-normalize.ts",
	]
	note: "media decoding, sizing and upload stream bounds without a database container"
}

_acceptanceSources: ["tests/acceptance.ts", "tests/addresses.ts", "tests/db.ts", "tests/platform.ts", "tests/reads.ts", "tests/visual-ready.ts", ".pronto/bayt/**", ".pronto/shell/**"]

// The screens' invariants, walked in a browser against the running archive.
build: checks: "acceptance": {
	srcs:     _acceptanceSources
	priority: 1
	seeded:   false
	browser:  true
	database: true
	warm:     [pronto.#ScreenBattery.warm & {entrypoints: ["tests/acceptance.ts"]}]
	cmds:     ["\(pronto.#ScreenBattery.check); deno test \(pronto.#ScreenBattery.flags) --allow-all --unsafely-ignore-certificate-errors=caddy tests/acceptance.ts"]
	note:     "the ir's screen invariants against the running archive: levels, catalogue and search, a championship's structure, three languages, the dark twin and the screen range"
}

loop: surface: checks: "seed-data": {
	verb: "test"
	unit: {files: ["tools/seed_sql_test.py"], seeded: false}
	cmds: ["python3 -m unittest discover -s tools -p seed_sql_test.py"]
	note: "the SQL fixture is reproducible from crawled records and stays outside CUE compilation"
}

loop: surface: checks: "phase-rounds": {
	verb: "test"
	unit: {files: ["pipelines/rounds.yaml"], seeded: false}
	// The pipeline joins its rows to mecha's transaction markers through
	// cdc-trace.yaml's resources, which the transform loads by -r.
	cmds: ["use tools.nu [run-mise]; with-env {REDIS_URL: 'redis://localhost:6379'} { mise exec -- redpanda-connect test -r ((run-mise where github:bonisoft3/mecha | str trim) | path join services/transform/cdc-trace.yaml) pipelines/rounds.yaml }"]
	note: "the current and next phase rounds preserve the existing stream contract"
}

_authored: "image-renderers": {
	files: "tests/image-renderers.ts tests/weekday-renderer.ts"
	note:  "imported hexadecimal IDs, fixture mappings, country aliases, neutral badges and localized weekdays"
}

_authored: "team-chart-renderer": {
	files: "tests/team-chart-renderer.ts"
	note:  "pure chart geometry, accessible links and safe SVG node output"
}
_authored: "read-capture": {
	files: "tests/read-capture.ts"
	note:  "SSR read capture owns asynchronous failures and includes both carried and network reads"
}
loop: surface: checks: "directory-pagination": {verb: "test", unit: {files: ["tests/directory-pagination.ts"], seeded: false}, cmds: ["\(pronto.#ScreenBattery.rule); mise exec -- deno test \(pronto.#ScreenBattery.flags) -A tests/directory-pagination.ts"], note: "one bounded directory read displays forty rows and derives the next page from its extra row"}

loop: surface: checks: "team-enrichment-import": {verb: "test", unit: {files: ["tools/team_enrichment_import_test.py"], seeded: false}, cmds: ["python3 -m unittest discover -s tools -p team_enrichment_import_test.py"], note: "legacy snapshot parsing, stable identity and validation are deterministic"}
loop: surface: checks: "cloudflare-policy":      {verb: "test", unit: {files: ["tools/publish-cloudflare.test.ts", "tools/bootstrap-cloudflare.test.ts"], seeded: false}, cmds: ["\((pronto.#Platform & {tree: "pronto"}).rule); mise exec -- deno test -A --no-check --config ($pronto | path join deno.json) --lock ($pronto | path join deno.lock) --frozen tools/publish-cloudflare.test.ts", "\(pronto.#Platforms.rule); mise exec -- deno test -A --no-check \(pronto.#Platforms.flags) tools/bootstrap-cloudflare.test.ts"], note: "Cloudflare composition preserves storage, secrets, snapshot isolation and demand rendering"}

loop: surface: verbs: "duckstream": {
	verb: "generate"
	cmds: ["\((pronto.#Platform & {tree: "pronto"}).rule); deno run --config ($pronto | path join deno.json) --lock ($pronto | path join deno.lock) --frozen -A duckstream/build.ts --compile"]
	note: "compile computation Duckstream SQL and translate the verified plans for DuckDB snapshots"
}
_testSuites: tests: "duckstream": {
	env: ["MISE_ENV"]
	seeded: false
	srcs: [
		"duckstream/**", "computations/**", ".pronto/cluster.json",
		"tests/deno.lock", "tests/portable-projections*.ts", "tests/odds-history-*.ts",
		"services/database/sql/050_portable_projections.sql", "tests/fixtures/**", "pipelines/*_benthos_test.yaml",
	]
	args: false
	do: "\((pronto.#Platform & {tree: "pronto"}).check); deno run --config ($pronto | path join deno.json) --lock ($pronto | path join deno.lock) --frozen --allow-read duckstream/build.ts --check; \(pronto.#Platforms.check); deno test \(pronto.#Platforms.flags) -A --unstable-worker-options duckstream/queries_test.ts duckstream/physical_test.ts duckstream/bounded-ratings_test.ts duckstream/bounded-chances_test.ts duckstream/bounded-projection_test.ts duckstream/standings_test.ts duckstream/standings-execution_test.ts duckstream/projections_test.ts tests/portable-projections_test.ts tests/odds-history-replay.ts tests/odds-history-capture-boundary.ts"
	note: "the committed SQL, plans, carriers and pure computation modules agree; the portable projections match their goldens, and PostgreSQL's native ones DuckDB's carriers"
}

out: pronto.#emit & {"code": code, "cluster": cluster, "terminal": terminal, "loop": loop, "build": build}
