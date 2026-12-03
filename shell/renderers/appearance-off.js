// An appearance's exit, then a resumed match's second interval after it.
export default function render(value) {
  const [off, on, again] = String(value ?? "").split("\u001f");
  return [on ? `${off} · ${on}–${again}` : off];
}

render;
