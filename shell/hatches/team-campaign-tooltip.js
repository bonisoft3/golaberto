let tooltipSerial = 0;

export default function mount(screen, { signal }) {
  const window = screen.ownerDocument.defaultView;
  let active = null;
  let dismissed = null;
  let focused = null;
  let touched = null;
  let endedTouch = null;

  const sampleFor = (node) => {
    if (!(node instanceof window.Element)) return null;
    const sample = node.closest('.team-chart__sample');
    const figure = sample?.closest('.team-chart--combined');
    const key = sample && Array.from(sample.classList).map((name) => name.match(/^team-chart__sample--(\d+)$/)).find(Boolean)?.[1];
    return figure && key !== undefined && screen.contains(figure) ? { sample, figure, key } : null;
  };
  const sameSample = (a, b) => a && b && a.figure === b.figure && a.key === b.key;
  const close = () => {
    const current = active;
    active = null;
    if (!current) return;
    current.sample.removeAttribute('aria-describedby');
    if (current.tooltip.isConnected && current.tooltip.matches(':popover-open')) current.tooltip.hidePopover();
  };
  const position = (entry, x, y) => {
    const style = window.getComputedStyle(entry.tooltip);
    const margin = Number.parseFloat(style.paddingLeft);
    const offset = margin * 1.5;
    const bounds = entry.tooltip.getBoundingClientRect();
    const left = x + offset + bounds.width <= window.innerWidth - margin ? x + offset : x - offset - bounds.width;
    const top = y + offset + bounds.height <= window.innerHeight - margin ? y + offset : y - offset - bounds.height;
    Object.assign(entry.tooltip.style, {
      left: `${Math.max(margin, Math.min(left, window.innerWidth - margin - bounds.width))}px`,
      top: `${Math.max(margin, Math.min(top, window.innerHeight - margin - bounds.height))}px`,
    });
  };
  const show = (entry, mode, x, y) => {
    if (!entry || sameSample(entry, dismissed)) return;
    if (!sameSample(entry, active)) {
      close();
      const tooltip = entry.figure.querySelector(`.team-chart__tooltip--${entry.key}`);
      if (!tooltip) throw new Error(`Campaign tooltip ${entry.key} is missing`);
      tooltip.setAttribute('popover', 'manual');
      tooltip.setAttribute('role', 'tooltip');
      if (!tooltip.id) {
        do { tooltipSerial += 1; } while (screen.ownerDocument.getElementById(`team-campaign-tooltip-${tooltipSerial}`));
        tooltip.id = `team-campaign-tooltip-${tooltipSerial}`;
      }
      active = { ...entry, tooltip, mode };
      tooltip.showPopover();
    }
    if (active.sample !== entry.sample) {
      active.sample.removeAttribute('aria-describedby');
      active.sample = entry.sample;
    }
    if (active.sample.getAttribute('aria-describedby') !== active.tooltip.id) {
      active.sample.setAttribute('aria-describedby', active.tooltip.id);
    }
    active.mode = mode;
    position(active, x, y);
  };
  const showFocused = () => {
    if (!focused) return;
    const bounds = focused.sample.getBoundingClientRect();
    show(focused, 'focus', bounds.right, bounds.bottom);
  };
  screen.addEventListener('pointerover', (event) => {
    if (event.pointerType === 'touch') return;
    show(sampleFor(event.target), 'pointer', event.clientX, event.clientY);
  }, { signal });
  screen.addEventListener('pointermove', (event) => {
    if (event.pointerType === 'touch') return;
    show(sampleFor(event.target), 'pointer', event.clientX, event.clientY);
  }, { signal });
  screen.addEventListener('pointerout', (event) => {
    if (event.pointerType === 'touch') return;
    const from = sampleFor(event.target);
    if (!from || sameSample(from, sampleFor(event.relatedTarget))) return;
    if (sameSample(from, dismissed)) dismissed = null;
    if (active?.mode === 'pointer' && sameSample(from, active)) {
      close();
      showFocused();
    }
  }, { signal });
  screen.addEventListener('focusin', (event) => {
    const entry = sampleFor(event.target);
    focused = entry;
    dismissed = null;
    showFocused();
  }, { signal });
  screen.addEventListener('focusout', (event) => {
    const entry = sampleFor(event.target);
    if (!entry || sameSample(entry, sampleFor(event.relatedTarget))) return;
    if (sameSample(entry, focused)) focused = null;
    if (sameSample(entry, dismissed)) dismissed = null;
    if (active?.mode === 'focus' && sameSample(entry, active)) close();
  }, { signal });
  screen.addEventListener('touchend', (event) => {
    endedTouch = { sample: sampleFor(event.target), time: event.timeStamp };
  }, { passive: true, signal });
  window.addEventListener('click', (event) => {
    const entry = sampleFor(event.target);
    const touchClick = event.pointerType === 'touch' ||
      (!event.pointerType && event.detail > 0 && endedTouch &&
        event.timeStamp - endedTouch.time <= 500 && sameSample(entry, endedTouch.sample));
    endedTouch = null;
    if (!touchClick) return;
    if (!entry) {
      if (active?.mode === 'touch') focused = null;
      touched = null;
      close();
      return;
    }
    dismissed = null;
    if (sameSample(entry, touched)) {
      touched = null;
      if (entry.sample.matches('a[href]')) return;
      event.preventDefault();
      close();
      return;
    }
    touched = entry;
    show(entry, 'touch', event.clientX, event.clientY);
    event.preventDefault();
  }, { capture: true, signal });
  window.addEventListener('keydown', (event) => {
    if (event.key !== 'Escape' || !active) return;
    dismissed = active;
    touched = null;
    close();
  }, { signal });
  const viewportChanged = () => {
    const touchActive = active?.mode === 'touch';
    if (touchActive) focused = null;
    touched = null;
    endedTouch = null;
    close();
    if (touchActive || !focused) return;
    const bounds = focused.sample.getBoundingClientRect();
    if (bounds.right > 0 && bounds.bottom > 0 && bounds.left < window.innerWidth && bounds.top < window.innerHeight) showFocused();
  };
  window.addEventListener('scroll', viewportChanged, { capture: true, signal });
  window.addEventListener('resize', viewportChanged, { signal });
  const observer = new window.MutationObserver((records) => {
    if (focused && !screen.contains(focused.sample)) focused = null;
    if (!active) return;
    if (!active.figure.isConnected || records.some((record) => active.figure.contains(record.target))) close();
  });
  observer.observe(screen, {
    childList: true, subtree: true, attributes: true, characterData: true,
    attributeFilter: ['aria-label', 'href', 'cx', 'cy', 'points', 'height', 'width'],
  });
  const cleanup = () => { observer.disconnect(); close(); dismissed = null; focused = null; touched = null; };
  signal.addEventListener('abort', cleanup, { once: true });
  return cleanup;
}
