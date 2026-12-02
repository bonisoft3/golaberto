/// <reference lib="dom" />
import { chromium, type Request } from 'npm:playwright@1.65.1';

const [base, name, slug, label, output, bundle, repeats = '3'] = Deno.args;
if (!base || !name || !slug || !label || !output) {
  throw new Error('usage: measure-player-waves.ts base name slug label output [expected-client-bundle|-] [runs]');
}
const runs = Number(repeats);
if (!Number.isSafeInteger(runs) || runs < 1) throw new Error('runs must be positive');
await Deno.mkdir(output, { recursive: true });
const active = '.shell-screen:not([hidden]):not([inert]):not([data-entering]):not([data-served])';
const screen = `${active} [data-screen="jogador"]`;
const browser = await chromium.launch();
const results = [];
try {
  for (let run = 0; run < runs; run++) {
    const context = await browser.newContext({ ignoreHTTPSErrors: true, locale: 'pt-BR', timezoneId: 'America/Sao_Paulo', serviceWorkers: 'block', viewport: { width: 1366, height: 900 } });
    try {
      const page = await context.newPage();
      const errors: string[] = [];
      const clientHashes: Promise<string>[] = [];
      const digest = async (bytes: Uint8Array) => [...new Uint8Array(await crypto.subtle.digest('SHA-256', Uint8Array.from(bytes)))].map(byte => byte.toString(16).padStart(2, '0')).join('');
      page.on('response', response => {
        if (new URL(response.url()).pathname.endsWith('mecha-client.js')) clientHashes.push(response.body().then(digest));
      });
      page.on('pageerror', error => errors.push(error.message));
      await page.goto(`${base}/jogadores`);
      await page.locator(`${active} #players-directory-q`).fill(name);
      const link = page.locator(`${active} a[data-route="jogador"][data-param-slug="${slug}"]`);
      await link.waitFor();
      const servedHashes = await Promise.all(clientHashes);
      if (bundle && bundle !== '-' && (servedHashes.length !== 1 || servedHashes[0] !== await digest(await Deno.readFile(bundle)))) throw new Error(`served client does not match ${bundle}: ${servedHashes}`);
      const requests: { path: string; table: string | null; subset: boolean; live: boolean; startMs: number; endMs?: number; status?: number; bytes?: number; failure?: string }[] = [];
      const records = new Map<Request, typeof requests[number]>();
      const reading = new Set<Request>();
      const bodies: Promise<void>[] = [];
      const started = performance.now();
      let lastRead = started;
      page.on('request', request => {
        const url = new URL(request.url());
        if (!url.pathname.endsWith('/shape')) return;
        const record = { path: url.pathname + url.search, table: url.searchParams.get('table'), subset: [...url.searchParams.keys()].some(key => key.startsWith('subset__')), live: url.searchParams.get('live') === 'true', startMs: performance.now() - started };
        if (url.searchParams.has('secret')) throw new Error('server secret reached browser');
        requests.push(record);
        records.set(request, record);
        if (!record.live) { reading.add(request); lastRead = performance.now(); }
      });
      page.on('response', response => { const record = records.get(response.request()); if (record) record.status = response.status(); });
      page.on('requestfinished', request => {
        const record = records.get(request);
        if (!record) return;
        record.endMs = performance.now() - started;
        if (reading.delete(request)) lastRead = performance.now();
        bodies.push(request.sizes().then(size => { record.bytes = size.responseBodySize; }));
      });
      page.on('requestfailed', request => {
        const record = records.get(request);
        if (!record) return;
        record.failure = request.failure()?.errorText;
        if (reading.delete(request)) lastRead = performance.now();
      });
      await link.click();
      await page.locator(`${screen}[data-state="populated"]`).waitFor({ timeout: 60_000 }).catch(async error => {
        await page.screenshot({ path: `${output}/${label}-failure.png`, fullPage: true });
        await Deno.writeTextFile(`${output}/${label}-failure.json`, JSON.stringify({ errors, requests, html: await page.content() }, null, 2));
        throw error;
      });
      await page.waitForFunction(selector => {
        const root = document.querySelector(selector);
        return root && root.querySelectorAll('.player-games > li').length > 0 && !root.querySelector('.player-games [data-hydrating]');
      }, screen, { timeout: 60_000 }).catch(async error => {
        await page.screenshot({ path: `${output}/${label}-failure.png`, fullPage: true });
        await Deno.writeTextFile(`${output}/${label}-failure.json`, JSON.stringify({ errors, requests, html: await page.locator(screen).evaluateAll(roots => roots.map(root => root.outerHTML)) }, null, 2));
        throw error;
      });
      const readyMs = performance.now() - started;
      while (reading.size || performance.now() - lastRead < 500) {
        if (performance.now() - started > 90_000) throw new Error(`subset reads did not settle: ${JSON.stringify(requests)}`);
        await new Promise(resolve => setTimeout(resolve, 50));
      }
      await Promise.all(bodies);
      if (errors.length) throw new Error(errors.join('\n'));
      if (requests.some(request => request.subset && request.failure)) throw new Error(`failed subset reads: ${JSON.stringify(requests)}`);
      if (requests.some(request => request.status && request.status >= 400)) throw new Error(`failed reads: ${JSON.stringify(requests)}`);
      const content = await page.locator(`${screen} .player-games > li`).evaluateAll(rows => rows.map(row => ({ text: (row as HTMLElement).innerText.replace(/\s+/g, ' ').trim(), chips: [...row.querySelectorAll('.chips > li')].map(chip => chip.textContent?.trim()) })));
      const result = { label, run, name, slug, clientHashes: servedHashes, readyMs, settledMs: performance.now() - started, appearances: content.length, goalSubsetRequests: requests.filter(request => request.table === 'goal' && request.subset).length, shapeReads: requests.filter(request => !request.live).length, content, requests };
      results.push(result);
      await Deno.writeTextFile(`${output}/${label}.json`, JSON.stringify(results, null, 2) + '\n');
      if (run === 0) await page.screenshot({ path: `${output}/${label}.png`, fullPage: true });
      console.log(JSON.stringify({ label, run, appearances: result.appearances, goals: result.goalSubsetRequests, shapeReads: result.shapeReads, readyMs }));
    } finally { await context.close(); }
  }
} finally { await browser.close(); }
