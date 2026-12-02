import { assertEquals, assertRejects } from "jsr:@std/assert@1.0.11";
import { PGlite } from "npm:@electric-sql/pglite@0.5.17";
import { icuDataDir } from "npm:@electric-sql/pglite-icu-full@0.0.2";

Deno.test("indexed community directory preserves profiles, search, deletes and the scope floor", async () => {
  const db = await PGlite.create({ icuDataDir: await icuDataDir() });
  const a = "10000000-0000-4000-8000-000000000001", b = "10000000-0000-4000-8000-000000000002";
  try {
    await db.exec(`
      CREATE ROLE anon; CREATE ROLE app_user; CREATE ROLE service; CREATE ROLE electric;
      CREATE COLLATION golaberto_search (provider=icu,locale='und-u-ks-level1',deterministic=false);
      CREATE TABLE app_user(id uuid PRIMARY KEY,handle text NOT NULL,created_at timestamptz DEFAULT now());
      CREATE TABLE user_biography(id uuid DEFAULT gen_random_uuid(),app_user_id uuid UNIQUE REFERENCES app_user ON DELETE CASCADE,display_name text,location text,about_me text);
      CREATE TABLE user_avatar(id uuid,avatar_key text);
      CREATE TABLE user_activity(app_user_id uuid,comment_count bigint,edit_count bigint,last_edit_at timestamptz);
      GRANT SELECT ON app_user,user_biography,user_avatar,user_activity TO app_user;
      INSERT INTO app_user(id,handle) VALUES ('${a}','Alpha'),('${b}','Beta');
      INSERT INTO user_biography(app_user_id,display_name,location) VALUES ('${a}','  Vítor  ','São Paulo');
    `);
    await db.exec(await Deno.readTextFile(new URL(import.meta.resolve("mecha/services/database/rls/rls.sql"))));
    const old = await Deno.readTextFile(new URL("../services/database/sql/044_heavy_reads.sql", import.meta.url));
    await db.exec(old.slice(old.indexOf("CREATE OR REPLACE VIEW user_directory"),old.indexOf("NOTIFY pgrst")));
    const before = await db.query("SELECT * FROM user_directory ORDER BY id");
    await db.exec(await Deno.readTextFile(new URL("../services/database/sql/066_user_directory_read.sql", import.meta.url)));
    await db.exec(await Deno.readTextFile(new URL("../services/database/sql/066_user_directory_read.sql", import.meta.url)));
    assertEquals((await db.query("SELECT * FROM user_directory ORDER BY id")).rows,before.rows);
    await db.exec(`UPDATE app_user SET handle='Changed' WHERE id='${b}';
      UPDATE user_biography SET display_name='Þór',location='İstanbul' WHERE app_user_id='${a}';`);
    assertEquals((await db.query("SELECT id FROM user_directory WHERE search_key LIKE '%thor%'")).rows,[{id:a}]);
    await db.exec(`UPDATE user_biography SET app_user_id='${b}' WHERE app_user_id='${a}';`);
    assertEquals((await db.query("SELECT display_name FROM user_directory ORDER BY id")).rows,
      [{display_name:"Alpha"},{display_name:"Þór"}]);
    await db.exec(`DELETE FROM user_biography; INSERT INTO app_user(id,handle) VALUES (gen_random_uuid(),'New account');`);
    assertEquals((await db.query("SELECT count(*)::int n FROM user_directory_entry")).rows,[{n:3}]);
    await db.exec(`DELETE FROM app_user WHERE id='${a}';`);
    assertEquals((await db.query("SELECT count(*)::int n FROM user_directory_entry")).rows,[{n:2}]);
    await db.exec("SET ROLE app_user; SET app.scopes='public:';");
    assertEquals((await db.query("SELECT count(*)::int n FROM user_directory_entry")).rows,[{n:2}]);
    await assertRejects(()=>db.exec(`UPDATE user_directory_entry SET display_name='forged'`));
    await assertRejects(()=>db.exec(`SELECT refresh_user_directory_entries(ARRAY['${b}'::uuid])`));
    await db.exec("SET app.scopes='';");
    assertEquals((await db.query("SELECT count(*)::int n FROM user_directory_entry")).rows,[{n:0}]);
  } finally { await db.close(); }
});
