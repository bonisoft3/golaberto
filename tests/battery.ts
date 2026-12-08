import { appSuite } from "@bonisoft3/mecha/packages/machine-test/battery-deno.ts";

export const suite = appSuite("golaberto", new URL("../", import.meta.url));
