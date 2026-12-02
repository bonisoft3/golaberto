/// <reference lib="dom" />
import { chromium, type Request } from "npm:playwright@1.65.1";

const [base, label, output, count = "5"] = Deno.args;
if (!base || !label || !output) {
	throw new Error(
		"usage: measure-players.ts <base-url> <label> <output-directory> [runs]",
	);
}
const runs = Number(count);
if (!Number.isSafeInteger(runs) || runs < 1) {
	throw new Error("runs must be a positive integer");
}
await Deno.mkdir(output, { recursive: true });
const screen =
	'.shell-screen:not([hidden]):not([inert]):not([data-entering]):not([data-served]) .screen[data-screen="jogadores"][data-state="populated"]';
const rows = `${screen} .catalog-table tbody tr`;
const browser = await chromium.launch();
const results: unknown[] = [];

function category(address: string): string {
	const url = new URL(address);
	if (url.pathname.endsWith("/shape")) {
		return url.searchParams.get("live") === "true" ? "live-poll" : "shape-read";
	}
	if (/\/(rest|crud)\//.test(url.pathname)) return "rest-read";
	if (/\/(auth|session)\//.test(url.pathname)) return "identity";
	return "asset-or-document";
}

function safeAddress(address: string): string {
	const url = new URL(address);
	for (const key of [...url.searchParams.keys()]) {
		if (/token|secret|authorization|signature/i.test(key)) {
			url.searchParams.set(key, "REDACTED");
		}
	}
	return url.pathname + url.search;
}

try {
	for (let run = 0; run < runs; run++) {
		const context = await browser.newContext({
			ignoreHTTPSErrors: true,
			viewport: { width: 1366, height: 900 },
			locale: "pt-BR",
			timezoneId: "America/Sao_Paulo",
			serviceWorkers: "block",
		});
		try {
			const page = await context.newPage();
			const errors: string[] = [];
			page.on("pageerror", (error) => errors.push(error.message));
			const requests: {
				url: string;
				method: string;
				kind: string;
				start: number;
				status?: number;
				bytes?: number;
				failure?: string;
			}[] = [];
			const pending = new Set<Request>();
			const records = new Map<Request, typeof requests[number]>();
			let lastActivity = performance.now();
			page.on("request", (request) => {
				const record = {
					url: safeAddress(request.url()),
					method: request.method(),
					kind: category(request.url()),
					start: performance.now(),
				};
				requests.push(record);
				records.set(request, record);
				if (record.kind !== "live-poll") {
					pending.add(request);
					lastActivity = performance.now();
				}
			});
			page.on("response", (response) => {
				const record = records.get(response.request());
				if (record) record.status = response.status();
			});
			const byteReads: Promise<void>[] = [];
			page.on("requestfinished", (request) => {
				if (pending.delete(request)) lastActivity = performance.now();
				byteReads.push(
					request.sizes().then((size) => {
						records.get(request)!.bytes = size.responseBodySize;
					}),
				);
			});
			page.on("requestfailed", (request) => {
				if (pending.delete(request)) lastActivity = performance.now();
				records.get(request)!.failure = request.failure()?.errorText;
			});
			const quiet = async () => {
				const deadline = performance.now() + 60_000;
				while (pending.size || performance.now() - lastActivity < 300) {
					if (performance.now() > deadline) {
						throw new Error(
							`Requests did not settle: ${
								[...pending].map((request) => safeAddress(request.url())).join(
									", ",
								)
							}`,
						);
					}
					await new Promise((resolve) => setTimeout(resolve, 50));
				}
				await Promise.all(byteReads);
			};
			const ready = async (expectedRows: number) => {
				await page.waitForFunction(
					({ selector, expected }) =>
						document.querySelectorAll(selector).length === expected,
					{ selector: rows, expected: expectedRows },
				);
				await page.waitForFunction((selector) => {
					const root = document.querySelector(selector);
					return root &&
						!root.querySelector('[data-hydrating], [data-state="loading"]');
				}, screen);
			};
			const phases: unknown[] = [];
			const measure = async (
				name: string,
				action: () => Promise<unknown>,
				expectedRows: number,
			) => {
				const first = requests.length;
				const started = performance.now();
				await action();
				await ready(expectedRows);
				const readyMs = performance.now() - started;
				await quiet();
				const batch = requests.slice(first);
				const failedReads = batch.filter((request) =>
					request.kind === "rest-read" &&
					(request.failure || (request.status ?? 0) >= 400)
				);
				if (failedReads.length) {
					throw new Error(
						`${name}: failed reads ${JSON.stringify(failedReads)}`,
					);
				}
				const content = await page.locator(rows).allTextContents();
				const hash = [
					...new Uint8Array(
						await crypto.subtle.digest(
							"SHA-256",
							new TextEncoder().encode(JSON.stringify(content)),
						),
					),
				].map((byte) => byte.toString(16).padStart(2, "0")).join("");
				phases.push({
					name,
					readyMs,
					settledMs: performance.now() - started,
					rows: content.length,
					contentHash: hash,
					counts: Object.fromEntries(
						[
							"shape-read",
							"live-poll",
							"rest-read",
							"identity",
							"asset-or-document",
						].map((kind) => [
							kind,
							batch.filter((request) => request.kind === kind).length,
						]),
					),
					responseBodyBytes: batch.reduce(
						(sum, request) => sum + (request.bytes ?? 0),
						0,
					),
					requests: batch.map(({ start, ...request }) => ({
						...request,
						startMs: start - started,
					})),
				});
				if (run === 0 && ["cold", "search"].includes(name)) {
					await page.screenshot({
						path: `${output}/${label}-${name}.png`,
						fullPage: true,
					});
				}
			};
			let ssrReads: string[] = [];
			let ssrRows = 0;
			await measure("cold", async () => {
				const response = await page.goto(`${base}/jogadores`, {
					waitUntil: "domcontentloaded",
				});
				if (response?.status() !== 200) {
					throw new Error(`Document status: ${response?.status()}`);
				}
				const html = await response.text();
				const carried = html.match(
					/<script[^>]*id="pronto-reads"[^>]*>([\s\S]*?)<\/script>/,
				);
				if (carried) ssrReads = Object.keys(JSON.parse(carried[1]));
				ssrRows = (html.match(/data-route="jogador"/g) ?? []).length;
			}, 40);
			const navigation = await page.evaluate(() => ({
				navigation: performance.getEntriesByType("navigation").map((entry) =>
					entry.toJSON()
				),
				paint: performance.getEntriesByType("paint").map((entry) =>
					entry.toJSON()
				),
			}));
			const firstPageText = await page.locator(rows).first().textContent();
			await measure("next-page", async () => {
				await page.locator("#players-directory-next").click();
				await page.waitForSelector(
					`${screen} .archive-pager[data-page-offset="40"]`,
				);
				await page.waitForFunction(({ selector, before }) => {
					const row = document.querySelector(selector);
					return row && row.textContent !== before;
				}, { selector: rows, before: firstPageText });
			}, 40);
			await measure("previous-page", async () => {
				await page.locator("#players-directory-previous").click();
				await page.waitForSelector(
					`${screen} .archive-pager[data-page-offset="0"]`,
				);
				await page.waitForFunction(
					({ selector, expected }) =>
						document.querySelector(selector)?.textContent === expected,
					{ selector: rows, expected: firstPageText },
				);
			}, 40);
			await measure(
				"search",
				() => page.locator("#players-directory-q").fill("viveros"),
				1,
			);
			await measure(
				"clear-search",
				() => page.locator("#players-directory-q").fill(""),
				40,
			);
			await measure(
				"reload",
				() => page.reload({ waitUntil: "domcontentloaded" }),
				40,
			);
			if (errors.length) throw new Error(errors.join("\n"));
			results.push({
				run,
				ssrAnswerCount: ssrReads.length,
				ssrReads,
				ssrPlayerLinks: ssrRows,
				navigation,
				phases,
			});
			await Deno.writeTextFile(
				`${output}/${label}.json`,
				JSON.stringify(
					{
						label,
						base,
						runs,
						browser: browser.version(),
						viewport: { width: 1366, height: 900 },
						serviceWorkers: "blocked",
						results,
					},
					null,
					2,
				) + "\n",
			);
			console.log(`${label}: run ${run + 1}/${runs} complete`);
		} catch (error) {
			const page = context.pages()[0];
			if (page) {
				await page.screenshot({
					path: `${output}/${label}-failure.png`,
					fullPage: true,
				});
				await Deno.writeTextFile(
					`${output}/${label}-failure.json`,
					JSON.stringify(
						{
							run,
							error: String(error),
							url: safeAddress(page.url()),
							text: await page.locator("body").innerText(),
						},
						null,
						2,
					),
				);
			}
			throw error;
		} finally {
			await context.close();
		}
	}
} finally {
	await browser.close();
}
