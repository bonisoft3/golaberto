import { suite } from "./battery.ts";
import { assertEquals, assertThrows } from "jsr:@std/assert@1.0.8";
import { evaluateRole } from "./platform.ts";

const test = suite({ id: "geography-label", host: "omnishell" });

test("geography translations preserve suffixes, aliases and explicit empty labels", async () => {
  const render = await evaluateRole(await Deno.readTextFile(new URL("../shell/renderers/geography-label.js", import.meta.url)), "renderer");
  const labels = JSON.stringify([["England", "Inglaterra"], ["England", "Inglaterra atual"], ["France", ""], ["__proto__", "Literal"]]);
  assertEquals(render(`England - League - 2026|${labels}`), ["Inglaterra atual - League - 2026"]);
  assertEquals(render(`France|${labels}`), [""]);
  assertEquals(render(`Unknown - Cup|${labels}`), ["Unknown - Cup"]);
  assertEquals(render(`__proto__|${labels}`), ["Literal"]);
  assertEquals(render(`constructor|${labels}`), ["constructor"]);
  assertEquals(render("Untranslated"), ["Untranslated"]);
  assertThrows(() => render("England|not-json"));
});
