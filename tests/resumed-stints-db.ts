import { suite } from "./battery.ts";
import { assertEquals } from "jsr:@std/assert@1";
import { replay } from "./db-pglite.ts";

const test = suite({ id: "resumed-stints-db", host: "pglite", origin: "authored" });

test("a resumed appearance counts both intervals and refuses an overlapping second one", async () => {
  const [home, away, championship, phase, game, player, appearance] = Array.from({ length: 7 }, () => crypto.randomUUID());
  const result = await replay(`BEGIN;
    INSERT INTO team(id,name,country) VALUES ('${home}','Stint home','Brasil'),('${away}','Stint away','Brasil');
    INSERT INTO championship(id,name,region_name,begins,ends) VALUES ('${championship}','Stint season','Brasil','2024-01-01','2024-12-31');
    INSERT INTO phase(id,championship_id,name) VALUES ('${phase}','${championship}','Stint phase');
    INSERT INTO game(id,phase_id,day,home_id,away_id,played,home_score,away_score)
      VALUES ('${game}','${phase}','2024-01-01','${home}','${away}',true,1,0);
    INSERT INTO player(id,name) VALUES ('${player}','Stint player');
    INSERT INTO player_game(id,game_id,player_id,side,on_minute,off_minute,bench,additional_on,additional_off)
      VALUES ('${appearance}','${game}','${player}','home',0,16,false,69,90);
    SET LOCAL ROLE service;
    SELECT refresh_player_stats();
    RESET ROLE;
    DO $$ BEGIN
      IF (SELECT minutes FROM player_appearance WHERE id='${appearance}') IS DISTINCT FROM 37
        OR (SELECT minutes FROM player_stat WHERE player_id='${player}') IS DISTINCT FROM 37
      THEN RAISE EXCEPTION 'the second interval was not counted'; END IF;
      BEGIN
        UPDATE player_game SET additional_on=10 WHERE id='${appearance}';
        RAISE EXCEPTION 'an overlapping second interval was accepted';
      EXCEPTION WHEN check_violation THEN NULL;
      END;
      BEGIN
        UPDATE player_game SET on_minute=20 WHERE id='${appearance}';
        RAISE EXCEPTION 'a reversed first interval was accepted beside a second';
      EXCEPTION WHEN check_violation THEN NULL;
      END;
      IF (SELECT (additional_on,additional_off) FROM match_lineup WHERE id='${appearance}') IS DISTINCT FROM (69,90)
      THEN RAISE EXCEPTION 'the lineup does not show the second interval'; END IF;
      BEGIN
        UPDATE player_game SET additional_off=NULL WHERE id='${appearance}';
        RAISE EXCEPTION 'a half-open second interval was accepted';
      EXCEPTION WHEN check_violation THEN NULL;
      END;
    END $$;
    SELECT 'ok'; ROLLBACK;`);
  assertEquals(result.split("\n").at(-1), "ok");
});
