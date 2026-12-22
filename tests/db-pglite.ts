import { resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { releaseScripts, clusterSteps } from "@bonisoft3/pronto/bundle/edge-scripts.ts";
import { coverageSql, replay as replayMigration } from "@bonisoft3/mecha/packages/machine-test/check-sql.ts";
import { mechaPglite } from "@bonisoft3/mecha/packages/mecha-pglite/fetch.ts";
import { workerdFactory } from "@bonisoft3/mecha/packages/machine-test/workerd.ts";
import type { DatabaseFactory } from "@bonisoft3/mecha/packages/machine-test/snapshot.ts";
import { pljsTier } from "@bonisoft3/mecha/packages/mecha-browser/fence.ts";
import type { PgRollMigration } from "@bonisoft3/mecha/packages/pglite-workerd/scripts.ts";

// Keep Postgres text wire formatting for scalar/JSON/array OIDs instead of JS Date/object coercion.
const RAW_TEXT = (value: string) => value;
const RAW_PARSERS: Record<number, (value: string) => unknown> = {
  17: RAW_TEXT, // bytea
  20: RAW_TEXT, // int8
  114: RAW_TEXT, // json
  1000: RAW_TEXT, // _bool
  1005: RAW_TEXT, // _int2
  1007: RAW_TEXT, // _int4
  1009: RAW_TEXT, // _text
  1015: RAW_TEXT, // _varchar
  1016: RAW_TEXT, // _int8
  1082: RAW_TEXT, // date
  1114: RAW_TEXT, // timestamp
  1184: RAW_TEXT, // timestamptz
  1186: RAW_TEXT, // interval
  1700: RAW_TEXT, // numeric
  3802: RAW_TEXT, // jsonb
  3807: RAW_TEXT, // _jsonb
};

const app = fileURLToPath(new URL("../", import.meta.url));
const mecha = fileURLToPath(import.meta.resolve("@bonisoft3/mecha/"));

/** Splits a PostgreSQL script into individual statements across comments, quoted literals, and $$ blocks. */
export function splitSqlStatements(sql: string): string[] {
  const statements: string[] = [];
  let start = 0;
  let i = 0;
  let dollarTag: string | null = null;
  let quote: "'" | '"' | null = null;
  let lineComment = false;
  let blockDepth = 0;

  while (i < sql.length) {
    const ch = sql[i];
    const next = sql[i + 1];
    if (lineComment) {
      if (ch === "\n") lineComment = false;
      i++;
      continue;
    }
    if (blockDepth > 0) {
      if (ch === "/" && next === "*") {
        blockDepth++;
        i += 2;
      } else if (ch === "*" && next === "/") {
        blockDepth--;
        i += 2;
      } else i++;
      continue;
    }
    if (dollarTag !== null) {
      if (sql.startsWith(dollarTag, i)) {
        i += dollarTag.length;
        dollarTag = null;
      } else i++;
      continue;
    }
    if (quote !== null) {
      if (ch === quote) {
        if (next === quote) {
          i += 2;
          continue;
        }
        quote = null;
      } else if (quote === "'" && ch === "\\" && inEscapeString(sql, i)) {
        i += 2;
        continue;
      }
      i++;
      continue;
    }
    if (ch === "-" && next === "-") {
      lineComment = true;
      i += 2;
      continue;
    }
    if (ch === "/" && next === "*") {
      blockDepth = 1;
      i += 2;
      continue;
    }
    if (ch === "'" || ch === '"') {
      quote = ch;
      i++;
      continue;
    }
    if (ch === "$") {
      const m = /^\$(?:[A-Za-z_][A-Za-z0-9_]*)?\$/.exec(sql.slice(i));
      if (m) {
        dollarTag = m[0];
        i += dollarTag.length;
        continue;
      }
    }
    if (ch === ";") {
      const stmt = sql.slice(start, i).trim();
      if (stmt) statements.push(stmt);
      start = i + 1;
    }
    i++;
  }
  const tail = sql.slice(start).trim();
  if (tail) statements.push(tail);
  return statements;
}

function inEscapeString(sql: string, backslashAt: number): boolean {
  let k = backslashAt - 1;
  while (k >= 0 && sql[k] !== "'" && sql[k] !== ";") k--;
  return k >= 1 && (sql[k - 1] === "E" || sql[k - 1] === "e") && !/[A-Za-z0-9_$]/.test(sql[k - 2] ?? " ");
}

type PGliteDb = Awaited<ReturnType<DatabaseFactory>>;
let bootPromise: Promise<PGliteDb> | undefined;
let queue: Promise<unknown> = Promise.resolve();

async function openDatabase(): Promise<PGliteDb> {
  const shell = JSON.parse(await Deno.readTextFile(resolve(app, ".pronto/shell/index.json")));
  const pgroll: Record<string, PgRollMigration> = {};
  const pgrollDir = resolve(app, ".pronto/database/pgroll");
  try {
    for await (const file of Deno.readDir(pgrollDir)) {
      if (file.isFile && file.name.endsWith(".json")) {
        pgroll[file.name] = JSON.parse(await Deno.readTextFile(resolve(pgrollDir, file.name)));
      }
    }
  } catch (error) {
    if (!(error instanceof Deno.errors.NotFound)) throw error;
  }
  const release = await releaseScripts(
    app,
    mecha,
    shell.migrations,
    pgroll,
    await clusterSteps(resolve(app, ".pronto/cluster.json")),
  );
  const create = await workerdFactory(await mechaPglite(resolve(app, ".pronto/development"), true));
  const db = await create({});
  await db.exec("CREATE SCHEMA pgroll; CREATE TABLE pgroll.migrations (schema name NOT NULL, name text NOT NULL)");
  for (const script of release.scripts) {
    const sql = script.sql ?? coverageSql(script.name, pgroll[script.name]);
    await replayMigration(db, pljsTier(sql));
  }
  try {
    const engines = await Deno.readTextFile(resolve(pgrollDir, "engines.sql"));
    await replayMigration(db, engines);
  } catch (error) {
    if (!(error instanceof Deno.errors.NotFound)) throw error;
  }
  return db;
}

function getDatabase(): Promise<PGliteDb> {
  if (!bootPromise) bootPromise = openDatabase();
  return bootPromise;
}

const formatCell = (value: unknown) => value == null ? "" : value === true ? "t" : value === false ? "f" : String(value);

/** Runs a script of one statement or many in PGlite, formatted like `psql -At`. */
export function query(script: string): Promise<string> {
  const run = queue.then(async () => {
    const db = await getDatabase();
    const statements = splitSqlStatements(script);
    const lines: string[] = [];
    try {
      for (const stmt of statements) {
        const result = await db.query<unknown[]>(stmt, undefined, { rowMode: "array", parsers: RAW_PARSERS });
        for (const row of result.rows) {
          lines.push(row.map(formatCell).join("|"));
        }
      }
      return lines.join("\n");
    } catch (error) {
      await db.exec("ROLLBACK");
      throw error;
    }
  });
  queue = run.catch(() => {});
  return run;
}

export function replay(script: string): Promise<string> {
  return query(pljsTier(script));
}

export const refused = (e: unknown): e is Error & { code: string } =>
  typeof e === "object" && e !== null && typeof (e as { code?: unknown }).code === "string" &&
  (e as { code: string }).code.startsWith("23");
