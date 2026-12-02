SET lock_timeout = '5s';
SET statement_timeout = '10min';
BEGIN;

CREATE TABLE IF NOT EXISTS user_directory_entry (
  id uuid PRIMARY KEY REFERENCES app_user(id) ON DELETE CASCADE,
  display_name text NOT NULL,
  search_key text COLLATE golaberto_search NOT NULL,
  scope_id text GENERATED ALWAYS AS ('public:') STORED NOT NULL
);
CALL rls_protect('user_directory_entry');
DROP POLICY IF EXISTS user_directory_entry_read ON user_directory_entry;
CREATE POLICY user_directory_entry_read ON user_directory_entry FOR SELECT TO app_user,service USING (true);
REVOKE ALL ON user_directory_entry FROM PUBLIC,anon,app_user,service,electric;
GRANT SELECT ON user_directory_entry TO app_user,service;

CREATE OR REPLACE FUNCTION refresh_user_directory_entries(targets uuid[]) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
BEGIN
  -- Account and biography writes must capture each other's committed values.
  PERFORM id FROM app_user WHERE id=ANY(targets) ORDER BY id FOR NO KEY UPDATE;
  INSERT INTO user_directory_entry AS e(id,display_name,search_key)
  SELECT u.id,coalesce(nullif(trim(p.display_name),''),u.handle),
    replace(replace(replace(coalesce(p.display_name,'')||' '||u.handle||' '||coalesce(p.location,''),
      'ı','i'),'þ','th'),'Þ','th') COLLATE golaberto_search
  FROM app_user u LEFT JOIN user_biography p ON p.app_user_id=u.id
  WHERE u.id=ANY(targets)
  ON CONFLICT(id) DO UPDATE SET display_name=EXCLUDED.display_name,search_key=EXCLUDED.search_key
  WHERE (e.display_name,e.search_key COLLATE "C")
    IS DISTINCT FROM (EXCLUDED.display_name,EXCLUDED.search_key COLLATE "C");
END $$;

CREATE OR REPLACE FUNCTION mark_user_directory_entries() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE key text := CASE TG_TABLE_NAME WHEN 'app_user' THEN 'id' ELSE 'app_user_id' END; targets uuid[];
BEGIN
  IF TG_OP='INSERT' THEN
    EXECUTE format('SELECT array_agg(DISTINCT %I) FROM new_rows',key) INTO targets;
  ELSIF TG_OP='DELETE' THEN
    EXECUTE format('SELECT array_agg(DISTINCT %I) FROM old_rows',key) INTO targets;
  ELSE
    EXECUTE format('SELECT array_agg(DISTINCT id) FROM (SELECT %I id FROM old_rows UNION SELECT %I FROM new_rows) s',key,key) INTO targets;
  END IF;
  IF targets IS NOT NULL THEN PERFORM refresh_user_directory_entries(targets); END IF;
  RETURN NULL;
END $$;
REVOKE ALL ON FUNCTION refresh_user_directory_entries(uuid[]),mark_user_directory_entries() FROM PUBLIC,anon,app_user,service,electric;

DO $$ DECLARE target text; BEGIN
  FOREACH target IN ARRAY ARRAY['app_user','user_biography'] LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS user_directory_insert ON %I',target);
    EXECUTE format('CREATE TRIGGER user_directory_insert AFTER INSERT ON %I REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION mark_user_directory_entries()',target);
    EXECUTE format('DROP TRIGGER IF EXISTS user_directory_update ON %I',target);
    EXECUTE format('CREATE TRIGGER user_directory_update AFTER UPDATE ON %I REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION mark_user_directory_entries()',target);
    EXECUTE format('DROP TRIGGER IF EXISTS user_directory_delete ON %I',target);
    EXECUTE format('CREATE TRIGGER user_directory_delete AFTER DELETE ON %I REFERENCING OLD TABLE AS old_rows FOR EACH STATEMENT EXECUTE FUNCTION mark_user_directory_entries()',target);
  END LOOP;
END $$;

INSERT INTO user_directory_entry(id,display_name,search_key)
SELECT u.id,coalesce(nullif(trim(p.display_name),''),u.handle),
  replace(replace(replace(coalesce(p.display_name,'')||' '||u.handle||' '||coalesce(p.location,''),
    'ı','i'),'þ','th'),'Þ','th') COLLATE golaberto_search
FROM app_user u LEFT JOIN user_biography p ON p.app_user_id=u.id
WHERE NOT EXISTS (SELECT 1 FROM user_directory_entry e WHERE e.id=u.id);
-- squawk-ignore require-concurrent-index-creation
CREATE INDEX IF NOT EXISTS user_directory_entry_name_idx ON user_directory_entry(display_name,id);
ANALYZE user_directory_entry;

CREATE OR REPLACE VIEW user_directory WITH (security_invoker=true) AS
SELECT u.id,u.handle,e.display_name,p.location,p.about_me,u.created_at AS joined_at,p.id AS biography_id,
  coalesce(s.comment_count,0) AS comment_count,coalesce(s.edit_count,0) AS edit_count,s.last_edit_at,
  e.search_key,NULL::bigint AS txid,e.scope_id,a.id AS avatar_id,
  to_char(u.created_at AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY') AS joined_on,a.avatar_key
FROM user_directory_entry e JOIN app_user u ON u.id=e.id
LEFT JOIN user_biography p ON p.app_user_id=e.id
LEFT JOIN user_avatar a ON a.id=e.id
LEFT JOIN user_activity s ON s.app_user_id=e.id;
NOTIFY pgrst,'reload schema';
COMMIT;
