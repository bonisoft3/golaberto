/// <reference lib="dom" />

import { suite } from "./battery.ts";
import { parseHTML } from "npm:linkedom@0.18.4";
import { assert, assertEquals, assertStringIncludes } from "jsr:@std/assert@1.0.11";
import renderNodes from "../shell/renderers/team-chart.js";
import positionOdds from "../shell/renderers/position-odds.js";
import { built } from "./terminal-nodes.ts";

const render = (value: string) => built(renderNodes(value));
import { buildNodes, evaluateRole } from "./platform.ts";

// Omnishell gives pure leaves the same context and event envelope as XState.
// deno-lint-ignore no-explicit-any
const positional = (leaf: any) => (state: any, event?: any, ...rest: any[]) => leaf({ context: state, event }, ...rest);

const SEP = "\u001f";
const input = (chart: unknown, title = "Rating history", locale = "en-GB") =>
  `${JSON.stringify(chart)}${SEP}${title}${SEP}${locale}`;
const combinedInput = (chart: unknown) =>
  `${input(chart, "Campanha", "pt-BR")}${SEP}Sem histórico${SEP}combined${SEP}${SEP}${SEP}${SEP}Pontos${SEP}Posição`;
const walk = (node: any): any[] =>
  typeof node === "string" ? [] : [node, ...(node.children ?? []).flatMap(walk)];
const withClass = (node: any, name: string): any[] =>
  walk(node).filter((item) => item.attrs?.class?.split(" ").includes(name));

const test = suite({ id: "team-chart-renderer", host: "omnishell" });

test("team chart handles empty, malformed, and invalid series as titled empty states", async () => {
  const source = await Deno.readTextFile(
    new URL("../shell/renderers/team-chart.js", import.meta.url),
  );
  const caged = await evaluateRole(source, "renderer");
  for (
    const value of [
      input({ kind: "line", series: [] }),
      input({
        kind: "line",
        series: [{ label: "A", points: [{ x: NaN, y: 2 }] }],
      }),
      `${"{"}${SEP}Rating history${SEP}en-GB`,
      input({ kind: "pie", series: [] }),
    ]
  ) {
    const nodes = render(value);
    assertEquals(caged(value), nodes);
    assertEquals(nodes[0].tag, "div");
    assertEquals((nodes[0] as any).attrs.class, "team-chart team-chart--empty");
    assertEquals((nodes[0] as any).children[0].children, ["Rating history"]);
  }
});

test("one point remains visible and gets localized accessible labels and a safe game link", async () => {
  const chart = {
    kind: "line",
    series: [{
      label: "Rating",
      points: [{ x: 2026, y: 7.25, label: "2026", href: "/jogo/123" }],
    }],
  };
  const nodes = render(input(chart, "Histórico de avaliação", "pt-BR"));
  const svg = nodes[0].children[1];
  assertEquals(nodes[0].tag, "figure");
  assertEquals(svg.tag, "svg");
  assertEquals(svg.attrs["aria-label"], "Histórico de avaliação");
  assertEquals(svg.children.filter((node: any) => node.tag === "text").slice(-2)
    .map((node: any) => node.children), [["2026"], ["2026"]],
    "one observation labels its actual date instead of padded numeric bounds");
  const group = svg.children.find((node: any) => node.tag === "g");
  assertEquals(
    group.children.length,
    1,
    "one point does not rely on a line segment",
  );
  const link = group.children[0];
  assertEquals(link.tag, "a");
  assertEquals(link.attrs.href, "/jogo/123");
  assertEquals(link.attrs.tabindex, 0);
  assertEquals(link.attrs["aria-label"], "Rating: 2026, 7,25");
  assertEquals(link.children[0].attrs.title, "Rating: 2026, 7,25");

  const caged = await evaluateRole(
    await Deno.readTextFile(
      new URL("../shell/renderers/team-chart.js", import.meta.url),
    ),
    "renderer",
  );
  assertEquals(caged(input(chart, "Histórico de avaliação", "pt-BR")), nodes);
});

test("multi-series lines and odds bars keep labels as text and reject non-local point links", () => {
  const rawLabel = `<script>alert(1)</script>`;
  const lines = render(input({
    kind: "line",
    series: [
      {
        label: rawLabel,
        points: [{ x: 1, y: 4, href: "https://outside.example" }, {
          x: 2,
          y: 8,
          href: "javascript:alert(1)",
        }],
      },
      { label: "Second", points: [{ x: 1, y: 3 }, { x: 2, y: 5 }] },
    ],
  }));
  const svg = lines[0].children[1];
  const groups = svg.children.filter((node: any) => node.tag === "g");
  assertEquals(groups.length, 2);
  assertStringIncludes(groups[0].attrs.class, "team-chart__series--1");
  assert(groups[0].children.some((node: any) => node.tag === "polyline"));
  assert(
    groups[0].children.every((node: any) => node.tag !== "a"),
    "external and executable links are omitted",
  );
  assertEquals(groups[0].attrs["aria-label"], rawLabel);
  assertEquals(groups[0].children[2].attrs.title, `${rawLabel}: 2, 8`);
  const bars = render(input({
    kind: "bars",
    yMin: 0,
    yMax: 10,
    series: [{ label: "Odds", points: [{ x: 1, y: 4 }, { x: 2, y: 9 }] }],
  }));
  const barGroup = bars[0].children[1].children.find((node: any) =>
    node.tag === "g"
  );
  assertEquals(barGroup.children.map((node: any) => node.tag), [
    "rect",
    "rect",
  ]);
  assertEquals(
    bars[0].children[1].children.filter((node: any) => node.tag === "text")
      .length,
    7,
    "y tick values and both x endpoints are visibly labeled",
  );
});

test("team chart folds game slugs into localized game links", async () => {
  const fold = positional(await evaluateRole(
    await Deno.readTextFile(new URL("../shell/handlers/team-chart-fold.js", import.meta.url)),
    "handler",
  ));
  const teamId = "22222222-2222-4222-8222-222222222222";
  const result = fold({
    rows: {
      view: [{
        id: "chart-state",
        team_id: teamId,
        compare_id: teamId,
        metric: "rating",
        game_prefix: "/jogo/",
        series_json: "",
      }],
      memberships: [{}, {}, {}, {}],
      standings: [{ points: 12 }, { points: 7 }],
      zones: [{ name: "Qualify", first: 1, last: 2, color: "#abcdef" }],
    },
    items: [{
      team_id: teamId,
      game: { slug: "home-x-away-2026-01-01", home: { name: "Home" }, away: { name: "Away" }, home_score: 0, away_score: 1 },
      sequence: 1,
      points: 7.25,
      position: 1,
      result: "w",
      day: "2026-01-01",
      team: { name: "Home" },
    }],
  });

  assertEquals(JSON.parse(result.updates[0].row.series_json), {
    kind: "line",
    invert: false,
    series: [{
      id: teamId,
      role: "primary",
      label: "Home",
      points: [{
        x: 1,
        y: 7.25,
        position: 1,
        result: "w",
        label: "2026-01-01",
        href: "/jogo/home-x-away-2026-01-01",
        game: { home: "Home", away: "Away", home_score: 0, away_score: 1 },
      }],
    }],
  });
  const comparisonId = "33333333-3333-4333-8333-333333333333";
  const comparison = fold({
    rows: { view: [{ id: "chart-state", team_id: teamId, compare_id: comparisonId,
      game_prefix: "/jogo/", series_json: "" }] },
    items: [{ team_id: comparisonId, game: { slug: "match" }, sequence: 1,
      points: 3, position: 1, result: "w", day: "2026-01-01", team: { name: "Away" } }],
  });
  assertEquals(JSON.parse(comparison.updates[0].row.series_json).series[0].role, "comparison");
});

test("campaign context updates only its own metadata", async () => {
  const fold = positional(await evaluateRole(
    await Deno.readTextFile(new URL("../shell/handlers/team-chart-context.js", import.meta.url)), "handler",
  ));
  const state = { rows: {
    view: [{ id: "chart-state", series_json: "keep", context_json: "" }],
    memberships: [{}, {}, {}, {}],
    standings: [{ points: 12 }, { points: 7 }],
    zones: [{ name: "Qualify", first: 1, last: 2, color: "#abcdef" }],
  }, items: [] };
  const result = fold(state);
  assertEquals(result.updates.length, 1);
  assertEquals(Object.keys(result.updates[0].row), ["context_json"]);
  assertEquals(JSON.parse(result.updates[0].row.context_json), {
    groupSize: 4, zones: [{ name: "Qualify", first: 1, last: 2, color: "#abcdef" }], pointsMax: 13,
  });
  state.rows.view[0].context_json = result.updates[0].row.context_json;
  assertEquals(fold(state), { updates: [] });
});

test("campaign geometry reads separate context without replacing series", async () => {
  const chart = { kind: "line", groupSize: 2, zones: [], pointsMax: 4, series: [{
    label: "Team", points: [{ x: 1, y: 4, position: 2 }],
  }] };
  const context = { groupSize: 4, pointsMax: 8, zones: [{ first: 1, last: 2, color: "#abcdef" }], series: [] };
  const value = combinedInput(chart) + SEP + JSON.stringify(context);
  const figure = render(value)[0];
  const source = await Deno.readTextFile(new URL("../shell/renderers/team-chart.js", import.meta.url));
  assertEquals((await evaluateRole(source, "renderer"))(value), [figure]);
  assertEquals(withClass(figure, "team-chart__zone")[0].attrs.height, 140);
  assertEquals(withClass(figure, "team-chart__point--position")[0].attrs.cy, 115);
  assertEquals(withClass(figure, "team-chart__bar")[0].attrs.height, 140);
  const initial = render(combinedInput(chart) + SEP + "{}")[0];
  assertEquals(withClass(initial, "team-chart__point--position")[0].attrs.cy, 220);
});

test("team chart nodes build recursively in the SVG namespace", () => {
  const svgNS = "http://www.w3.org/2000/svg";
  const htmlNS = "http://www.w3.org/1999/xhtml";
  const { document } = parseHTML("<html><body></body></html>");
  const malicious = "<script>alert(1)</script>";
  const nodes = render(input({
    kind: "line",
    series: [{ label: malicious, points: [{ x: 1, y: 2, href: "/jogo/1" }] }],
  }, malicious));
  const target = document.createElement("div");
  buildNodes(nodes, target);
  const svg = target.children[0].children[1];
  const walk = (
    node: any,
  ): any[] => [node, ...(node.children ?? []).flatMap(walk)];
  const tree = walk(svg);
  assertEquals(
    tree.filter((node) => node.namespaceURI !== undefined).every((node) =>
      node.namespaceURI === svgNS
    ),
    true,
  );
  assertEquals(target.children[0].namespaceURI, htmlNS);
  assertEquals(tree.some((node) => node.localName === "script"), false);
  assertStringIncludes(svg.textContent, malicious);
  buildNodes(render(combinedInput({
    kind: "line", groupSize: 8, zones: [{ first: 1, last: 2, color: "#abcdef", name: malicious }],
    series: [{ label: malicious, points: [{ x: 1, y: 42, position: 2, href: "/jogo/1" }] }],
  })), target);
  assertEquals(target.children[0].children[2].namespaceURI, htmlNS);
  assertEquals(target.children[0].children[2].children[0].namespaceURI, htmlNS);
  assertEquals(walk(target.children[0].children[1])
    .filter((node) => node.namespaceURI !== undefined)
    .every((node) => node.namespaceURI === svgNS), true);

  const refuses = (node: any) => {
    const badTarget = document.createElement("div");
    try {
      buildNodes([node], badTarget);
      return false;
    } catch {
      return true;
    }
  };
  assertEquals(refuses({ tag: "svg", children: [] }), false);
  for (const tag of ["script", "foreignObject", "image", "use", "animate"]) {
    assertEquals(
      refuses({ tag: "svg", children: [{ tag }] }),
      true,
      `${tag} is excluded`,
    );
  }
  for (const name of ["onclick", "style", "fill", "data-live"]) {
    assertEquals(
      refuses({ tag: "svg", attrs: { [name]: "forged" } }),
      true,
      `${name} is excluded`,
    );
  }
  const hostile = document.createElement("div");
  buildNodes([{
    tag: "svg",
    children: [{
      tag: "a",
      attrs: { href: "javascript:alert(1)" },
      children: ["point"],
    }],
  }], hostile);
  assertEquals(hostile.children[0].children[0].getAttribute("href"), null);
  assertEquals(hostile.children[0].children[0].textContent, "point");
});

test("campaign metric changes project the same observations without a source mutation", () => {
  const chart = {kind:"line",series:[{label:"Team",points:[{x:1,y:3,position:1,label:"2026-01-01",href:"/jogo/1"}]}]};
  const value = input(chart,"Campaign","en-GB") + "\u001f\u001fposition";
  const svg = render(value)[0].children[1];
  const link = svg.children.find((node: any) => node.tag === "g").children[0];
  assertEquals(link.attrs["aria-label"], "Team: 2026-01-01, 1");
});

test("custom rating dates filter the bounded series and report inverted dates", () => {
  const day = (value: string) => Date.parse(`${value}T00:00:00Z`);
  const chart = {kind:"line",series:[{label:"Rating",points:[
    {x:day("2026-01-01"),y:10,label:"2026-01-01"},
    {x:day("2026-02-01"),y:20,label:"2026-02-01"},
    {x:day("2026-03-01"),y:30,label:"2026-03-01"},
  ]}]};
  const selected = render(`${input(chart)}${SEP}${SEP}date${SEP}2026-02-01${SEP}2026-03-01${SEP}Invalid range`)[0];
  const selectedSvg = selected.children[1];
  const selectedPoints = selectedSvg.children.find((node: any) => node.tag === "g").children.filter((node: any) => node.tag === "circle");
  assertEquals(selectedPoints.length, 2, "both inclusive date boundaries remain visible");
  assertEquals(selectedPoints.map((node: any) => node.attrs.title), [
    "Rating: 2026-02-01, 20",
    "Rating: 2026-03-01, 30",
  ]);

  const inverted = render(`${input(chart)}${SEP}${SEP}date${SEP}2026-03-01${SEP}2026-02-01${SEP}Invalid range`)[0];
  assertEquals(inverted.children[1].children.find((node: any) => node.tag === "g").children.length, 4);
  assertEquals(inverted.children.at(-1).attrs.class, "team-chart__selection team-chart__selection--invalid");
  assertEquals(inverted.children.at(-1).children, ["Invalid range"]);
});

test("campaign paints outcome bars, rank zones, and better ranks higher", async () => {
  const chart = {
    kind: "line", groupSize: 4, pointsMax: 10,
    zones: [
      { first: 1, last: 1, color: "champion", name: "Champion" },
      { first: 1, last: 2, color: "#abcdef", name: "Qualify" },
      { first: 4, last: 4, color: "#ff0000" },
      { first: 1, last: 4, color: "url(https://evil)" },
    ],
    series: [{ label: "A", points: [
      { x: 1, y: 3, position: 4, result: "w", href: "/jogo/1" },
      { x: 2, y: 4, position: 2, result: "d" },
      { x: 3, y: 4, position: 1, result: "l" },
    ] }],
  };
  const value = combinedInput(chart);
  const figure = render(value)[0];
  const svg = withClass(figure, "team-chart__svg")[0];
  assertEquals(svg.attrs.viewBox, "0 0 550 300");
  const zones = withClass(figure, "team-chart__zone");
  assertEquals(zones.map((zone) => [zone.attrs.y, zone.attrs.height, zone.attrs.fill]), [
    [220, 70, "#ff0000"], [10, 140, "#abcdef"], [10, 70, undefined],
  ]);
  assertEquals(zones[2].attrs.class, "team-chart__zone zone-paint--champion");
  assertEquals(withClass(figure, "zone-paint--hex").length, 2);
  const bars = withClass(figure, "team-chart__bar");
  assertEquals(bars.map((bar) => bar.attrs.class), ["team-chart__bar team-chart__bar--w", "team-chart__bar team-chart__bar--d", "team-chart__bar team-chart__bar--l"]);
  assertEquals(bars.map((bar) => bar.attrs.height), [84, 112, 112]);
  const ranks = withClass(figure, "team-chart__point--position");
  assertEquals(ranks.map((rank) => rank.attrs.cy), [255, 115, 45]);
  assertEquals(ranks.map((rank) => rank.attrs.r), [3, 3, 3]);
  assertEquals(withClass(figure, "team-chart__line--position").length, 1);
  assertEquals(withClass(figure, "team-chart__grid").length, 7);
  assertEquals(withClass(figure, "team-chart__axis-value").length, 0);
  assertEquals(withClass(figure, "team-chart__link")[0].attrs["aria-label"], "A: 1, — — × — —, Pontos: 3, Posição: 4");
  const source = await Deno.readTextFile(new URL("../shell/renderers/team-chart.js", import.meta.url));
  assertEquals((await evaluateRole(source, "renderer"))(value), [figure]);
});

test("campaign points deductions remain visible below zero", () => {
  const chart = render(combinedInput({ kind: "line", series: [{
    label: "Team", points: [{ x: 1, y: 3, position: 1 }, { x: 2, y: -2, position: 2 }],
  }] }))[0];
  const [positive, negative] = withClass(chart, "team-chart__bar");
  assertEquals(negative.attrs.y, positive.attrs.y + positive.attrs.height);
  assert(negative.attrs.height > 0);
});

test("campaign comparison aligns paired bars around each shared match", () => {
  const figure = render(combinedInput({ kind: "line", groupSize: 2, series: [
    { label: "A", points: [{ x: 1, y: 3, position: 2, result: "w" }] },
    { label: "B", points: [{ x: 1, y: 1, position: 1, result: "d" }] },
  ] }))[0];
  const bars = withClass(figure, "team-chart__bar");
  const ranks = withClass(figure, "team-chart__point--position");
  assertEquals(bars.map((bar) => bar.attrs.width), [530 * .38, 530 * .38]);
  assert(Math.abs((bars[1].attrs.x - bars[0].attrs.x - bars[0].attrs.width) - 530 * .04) < 1e-9);
  assertEquals(ranks.map((rank) => rank.attrs.cx), [275, 275]);
  assertEquals(ranks.map((rank) => rank.attrs.cy), [220, 80]);
  const groups = withClass(figure, "team-chart__svg")[0].children.filter((node: any) => node.tag === "g");
  assertEquals(groups.map((group: any) => group.attrs.class), [
    "team-chart__series team-chart__series--1", "team-chart__series team-chart__series--2",
    "team-chart__positions team-chart__series--1", "team-chart__positions team-chart__series--2",
  ]);
  assertEquals(groups.map((group: any) => group.attrs["aria-label"]), ["A", "B", "A", "B"]);
});

test("a comparison without primary history retains its identity", () => {
  const figure = render(combinedInput({ kind: "line", groupSize: 2, series: [{
    role: "comparison", label: "B", points: [
      { x: 1, y: 3, position: 2, href: "/jogo/1" },
      { x: 2, y: 4, position: 1 },
    ],
  }] }))[0];
  const positions = withClass(figure, "team-chart__positions")[0];
  assertStringIncludes(positions.attrs.class, "team-chart__series--2");
  assertEquals(positions.attrs["aria-label"], "B");
  assertEquals(withClass(positions, "team-chart__line--position").length, 1);
  assertEquals(withClass(positions, "team-chart__link")[0].attrs["aria-label"], "B: 1, — — × — —, Pontos: 3, Posição: 2");
  assertEquals(withClass(figure, "team-chart__legend--2")[0].children, ["B"]);
});

test("campaign preserves missing dimensions, safe links, and single observations", () => {
  const chart = { kind: "line", groupSize: 1, series: [{ label: "Team", points: [
    { x: 1, y: 3, position: 1, href: "/jogo/1" },
    { x: 2, y: 6, position: null, href: "//outside.example" },
    { x: 3, y: null, position: 1, href: "javascript:alert(1)" },
    { x: 4, y: 9, position: 2, href: "/bad\nlink" },
  ] }] };
  const figure = render(combinedInput(chart))[0];
  assertEquals(withClass(figure, "team-chart__bar").length, 3);
  assertEquals(withClass(figure, "team-chart__point--position").length, 2);
  assertEquals(withClass(figure, "team-chart__line--position").length, 0);
  assertEquals(withClass(figure, "team-chart__link").map((link) => link.attrs.tabindex), [-1, 0]);
  const single = render(combinedInput({ ...chart, series: [{ label: "Team", points: [chart.series[0].points[0]] }] }))[0];
  assertEquals(withClass(single, "team-chart__bar").length, 1);
  assertEquals(withClass(single, "team-chart__point--position")[0].attrs.cy, 150);
  assertEquals(withClass(single, "team-chart__line--position").length, 0);
  for (const points of [[], [{ x: 1, y: null, position: 0 }], [{ x: null, y: 3, position: 1 }]]) {
    const empty = render(combinedInput({ ...chart, series: [{ label: "Team", points }] }));
    assertEquals((empty[0] as any).attrs.class, "team-chart team-chart--empty");
  }
});


test("campaign samples share a localized tooltip for each observation", async () => {
  const chart = { id: "group:team", kind: "line", groupSize: 4, series: [
    { label: "Home <team>", points: [{ x: 1, y: 3.5, position: 2, label: "2026-01-01", href: "/jogo/1", game: { home: "Home <team>", away: "Away", home_score: 0, away_score: 1 } }] },
    { label: "Away", role: "comparison", points: [{ x: 1, y: null, position: 1, href: "//unsafe", game: { home: "Home", away: "Away", home_score: 0, away_score: 1 } }, { x: 2, y: 0, position: null, game: { home: null, away: "Away", home_score: -1, away_score: 1.5 } }] },
  ] };
  const value = combinedInput(chart);
  const figure = render(value)[0];
  const samples = withClass(figure, "team-chart__sample");
  const tips = withClass(figure, "team-chart__tooltip");
  assertEquals(tips.length, 3);
  assertEquals(withClass(figure, "team-chart__sample--0").length, 2);
  assertEquals(withClass(figure, "team-chart__tooltip--0").length, 1);
  assertEquals(tips[0].children.map((p: any) => p.children[0]), ["Home <team>", "Home <team> 0 × 1 Away", "Pontos: 3,5, Posição: 2"]);
  assertEquals(tips[1].children.map((p: any) => p.children[0]), ["Away", "Home 0 × 1 Away", "Pontos: —, Posição: 1"]);
  assertEquals(tips[2].children.map((p: any) => p.children[0]), ["Away", "— — × — Away", "Pontos: 0, Posição: —"]);
  assertEquals(withClass(figure, "team-chart__sample--1")[0].tag, "g");
  assertEquals(withClass(withClass(figure, "team-chart__sample--1")[0], "team-chart__hit")[0].attrs.tabindex, 0);
  assertEquals(withClass(withClass(figure, "team-chart__sample--2")[0], "team-chart__hit")[0].attrs.tabindex, 0);
  assertEquals(withClass(figure, "team-chart__sample--0")[0].attrs["aria-label"], "Home <team>: 2026-01-01, Home <team> 0 × 1 Away, Pontos: 3,5, Posição: 2");
  assert(samples.every((s) => !s.attrs.title && !walk(s).some((n) => n.tag === "title")));
  assertEquals(withClass(figure, "team-chart__svg")[0].children.some((n: any) => n.tag === "title"), false);
  const other = render(combinedInput({ ...chart, id: "other:team" }))[0];
  assertEquals(withClass(other, "team-chart__tooltip--0").length, 1);
  const source = await Deno.readTextFile(new URL("../shell/renderers/team-chart.js", import.meta.url));
  assertEquals((await evaluateRole(source, "renderer"))(value), [figure]);
});

test("legacy position mode tick labels follow the inverted geometry", () => {
  const figure = render(input({ kind: "line", series: [{ label: "Team", points: [
    { x: 1, y: 30, position: 1 }, { x: 2, y: 0, position: 5 },
  ] }] }) + `${SEP}${SEP}position`)[0];
  assertEquals(withClass(figure, "team-chart__axis-value").slice(0, 5).map((tick) => tick.children[0]), ["1", "2", "3", "4", "5"]);
  assertEquals(withClass(figure, "team-chart__point").map((point) => point.attrs.cy), [18, 282]);
});

test("final-position inputs accept only their row-owned controls", async () => {
  const source = await Deno.readTextFile(new URL("../shell/handlers/chart-position-bound.js", import.meta.url));
  const handler = positional(await evaluateRole(source, "handler"));
  const row = {id:"group:team",range_from:"2",range_to:"8"};
  const state = {items:[row]};
  assertEquals(handler(state, {from:"group:team-from",value:""}, {field:"range_from",suffix:"-from"}), "");
  assertEquals(handler(state, {from:"group:team-from",value:" 020 "}, {field:"range_from",suffix:"-from"}), "020");
  assertEquals(handler(state, {from:"group:team-to",value:"5"}, {field:"range_from",suffix:"-from"}), "2");
  assertEquals(handler(state, {from:"group:team-reset"}, {operation:"matches",suffix:"-reset"}), true);
  assertEquals(handler(state, {from:"other-reset"}, {operation:"matches",suffix:"-reset"}), false);
  // A mistyped position once threw inside the machine's assign, so the
  // chart's own invalid-range message could never show.
  const current = JSON.stringify({positions:[
    {position:1,percent:12.5,current:true,reach:""}, {position:2,percent:37.5,current:false,reach:""}, {position:3,percent:50,current:false,reach:""},
  ],zones:[]});
  for (const value of ["0", "251", "2.5", "1e2", "wat"]) {
    const stored = handler(state, {from:"group:team-from",value}, {field:"range_from",suffix:"-from"});
    assertEquals(stored, value);
    const shown = positionOdds([current, "{}", "Final position", "pt-BR", "", "", "", "current", "graph",
      "Posição", "Probabilidade", "Posição atual", "Data", "Atuais", "Registro", "Impossível", "Possível", "Indefinido", "Sem histórico",
      stored, "3", "Probabilidade selecionada", "Intervalo inválido"].join(SEP))[0] as any;
    assertEquals(shown.children.at(-1).children, ["Intervalo inválido"]);
  }
});

test("rating series fold puts the selected period beside the date range", async () => {
  const source = await Deno.readTextFile(new URL("../shell/handlers/team-rating-series.js", import.meta.url));
  const fold = positional(await evaluateRole(source, "handler"));
  const view = {id: "team-rating-history-t", series_json: "{}", date_from: "2024-01-01"};
  const series = '{"kind":"line","series":[]}';
  assertEquals(fold({items: [{series_json: series}], rows: {view: [view]}}), {
    updates: [{op: "patch", entity: "archive_page", id: view.id, row: {series_json: series}}],
  });
  assertEquals(fold({items: [{series_json: series}], rows: {view: [{...view, series_json: series}]}}), {updates: []});
  assertEquals(fold({items: [], rows: {view: [{...view, series_json: series}]}}).updates[0].row, {series_json: "{}"});
  // First paint: the page row is still the fallback, so the fold stores it.
  assertEquals(fold({items: [{team_id: "t", period: "1y", series_json: series}], rows: {}}), {
    updates: [{op: "put", entity: "archive_page", id: "team-rating-history-t", row: {
      owner_id: "t", offset: 0, next_offset: 40, page: 1, state: "browsing",
      period: "1y", date_from: "", date_to: "", series_json: series,
    }}],
  });
  assertEquals(fold({items: [], rows: {}}), {updates: []});
});
