import { createShell } from "/omnishell/interpreter/shell.js";
import { scriptURL } from "/omnishell/interpreter/script-url.js";
const mount = document.getElementById("app");
if (!mount) throw new Error("boot: #app mount missing");

function initPersistentMasthead() {
  let backdrop = document.getElementById("shell-masthead");
  if (!backdrop) {
    backdrop = document.createElement("header");
    backdrop.id = "shell-masthead";
    backdrop.className = "masthead-backdrop";
    backdrop.setAttribute("aria-hidden", "true");
    backdrop.inert = true;
    document.body.prepend(backdrop);
  }

  function sync() {
    const active = document.querySelector(".shell-screen:not([hidden]) .masthead");
    if (!active) return;
    const desired = [...active.childNodes];
    const held = [...backdrop.childNodes];
    if (held.length !== desired.length || held.some((node, i) => !node.isEqualNode(desired[i]))) {
      backdrop.replaceChildren(...desired.map(node => node.cloneNode(true)));
    }
  }

  sync();
  const observer = new MutationObserver(sync);
  observer.observe(mount, { childList: true, subtree: true, attributes: true, attributeFilter: ["hidden", "aria-current", "href"] });
}

function initCrestOutlines() {
  const selector = '[data-text-format="team-badge"] > img';
  const filters = new Map();
  const canvas = document.createElement("canvas");
  canvas.width = canvas.height = 1;
  const colors = canvas.getContext("2d", { willReadFrequently: true });
  function svg(parent, tag, attributes = {}) {
    const node = document.createElementNS("http://www.w3.org/2000/svg", tag);
    for (const [key, value] of Object.entries(attributes)) node.setAttribute(key, String(value));
    parent.append(node);
    return node;
  }
  const root = svg(document.body, "svg", { width: 0, height: 0, "aria-hidden": true });
  root.style.position = "absolute";
  const defs = svg(root, "defs");

  function contrastFilter(backgrounds, size) {
    const key = [size, ...backgrounds].join("|");
    if (filters.has(key)) return filters.get(key);
    // Only CSS paint is sampled here. The crest itself may be a cross-origin image.
    colors.clearRect(0, 0, 1, 1);
    for (const color of backgrounds.toReversed()) {
      colors.fillStyle = color;
      colors.fillRect(0, 0, 1, 1);
    }
    const [r, g, b] = Array.from(colors.getImageData(0, 0, 1, 1).data, byte => {
      const s = byte / 255;
      return s <= 0.04045 ? s / 12.92 : ((s + 0.055) / 1.055) ** 2.4;
    });
    const surface = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    const visible = Array.from({ length: 128 }, (_, i) => {
      const pixel = (i + 0.5) / 128;
      return (Math.max(surface, pixel) + 0.05) / (Math.min(surface, pixel) + 0.05) >= 2.5 ? 1 : 0;
    });
    const id = "crest-contrast-" + filters.size;
    const filter = svg(defs, "filter", { id, x: "-20%", y: "-20%", width: "140%", height: "140%", "color-interpolation-filters": "linearRGB" });
    filter.style.colorScheme = surface > 0.2 ? "light" : "dark";
    svg(filter, "feColorMatrix", { values: ".2126 .7152 .0722 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 1 0" });
    svg(svg(filter, "feComponentTransfer"), "feFuncR", { type: "discrete", tableValues: visible.join(" ") });
    // A crest-wide, alpha-weighted average ignores transparent padding. Fade in
    // the edge when fewer than about one third of the painted pixels stand out.
    svg(filter, "feGaussianBlur", { stdDeviation: size / 2 });
    svg(filter, "feColorMatrix", { values: "0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  -64 0 0 0 22", result: "lowContrast" });
    svg(filter, "feFlood", { "flood-color": "var(--crest-outline)" });
    svg(filter, "feComposite", { in2: "lowContrast", operator: "in", result: "edge" });
    svg(filter, "feMorphology", { in: "SourceAlpha", operator: "dilate", radius: 1, result: "silhouette" });
    svg(filter, "feComposite", { in: "edge", in2: "silhouette", operator: "in" });
    const layers = svg(filter, "feMerge", { "color-interpolation-filters": "sRGB" });
    svg(layers, "feMergeNode");
    svg(layers, "feMergeNode", { in: "SourceGraphic" });
    const reference = 'url("#' + id + '")';
    filters.set(key, reference);
    return reference;
  }

  function update(image) {
    const backgrounds = [];
    for (let parent = image.parentElement; parent; parent = parent.parentElement) {
      const background = getComputedStyle(parent).backgroundColor;
      if (background === "rgba(0, 0, 0, 0)" || background === "transparent") continue;
      backgrounds.push(background);
      if (!background.startsWith("rgba(") && !background.includes(" / ")) break;
    }
    if (backgrounds.length) image.style.filter = contrastFilter(backgrounds, image.width);
  }
  function refresh(container) {
    if (container.matches(selector) && container.complete && container.naturalWidth) update(container);
    for (const image of container.querySelectorAll(selector)) {
      if (image.complete && image.naturalWidth) update(image);
    }
  }
  document.addEventListener("load", event => {
    if (event.target.matches?.(selector)) update(event.target);
    if (event.target.matches?.('link[rel="stylesheet"]')) refresh(mount);
  }, true);
  const observer = new MutationObserver(records => {
    const changed = new Set();
    for (const { type, target, addedNodes } of records) {
      if (type === "attributes" || target.matches?.("tbody, .games")) changed.add(target);
      else for (const node of addedNodes) {
        if (node instanceof Element) changed.add(node);
      }
    }
    for (const node of changed) if (node.isConnected) refresh(node);
  });
  observer.observe(mount, { subtree: true, childList: true, attributes: true, attributeFilter: ["data-zone", "data-state", "hidden"] });
  matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => refresh(mount));
  window.addEventListener("load", () => refresh(mount), { once: true });
  refresh(mount);
}

initPersistentMasthead();
initCrestOutlines();

createShell({ config: "./shell.json", mount, liveUpdates: false });

if ("serviceWorker" in navigator) {
  navigator.serviceWorker.register(scriptURL("/offline-first-sw.js"));
}
