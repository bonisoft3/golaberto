// Team history chart. The value is unit-separated: JSON, localized title, page
// locale, empty-state text, metric, a date range with its invalid-range text,
// and the combined chart's points and position labels. Geometry is SVG data;
// node creation, URL filtering, and text escaping remain owned by the terminal.
const SEP = "\u001f";
const SVG_W = 640;
const SVG_H = 320;
const LEFT = 52;
const RIGHT = 14;
const TOP = 18;
const BOTTOM = 38;
const PLOT_W = SVG_W - LEFT - RIGHT;

function finite(value) {
  return typeof value === "number" && Number.isFinite(value);
}

function localHref(value) {
  if (typeof value !== "string" || value[0] !== "/" || value[1] === "/") {
    return null;
  }
  if (/[\u0000-\u0020\u007f\\]/.test(value)) return null;
  return value;
}

function numberText(value, locale) {
  const text = String(Math.round(value * 100) / 100);
  return /^(pt|es|it|de|fr)/i.test(locale) ? text.replace(".", ",") : text;
}

// The UTC midnight of a y-m-d, in ms, as the chart's x axis carries dates; NaN
// for a spelling that is no calendar day. Calendar arithmetic (Hinnant's
// days_from_civil), since the cage denies `Date` with the clock it carries.
function isoDate(value) {
  if (value === "") return null;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return NaN;
  const [y0, m, d] = value.split("-").map(Number);
  const leap = y0 % 4 === 0 && (y0 % 100 !== 0 || y0 % 400 === 0);
  const last = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1];
  if (!(m >= 1 && m <= 12 && d >= 1 && d <= last)) return NaN;
  const y = m <= 2 ? y0 - 1 : y0;
  const era = Math.floor(y / 400);
  const yoe = y - era * 400;
  const doy = Math.floor((153 * (m + (m > 2 ? -3 : 9)) + 2) / 5) + d - 1;
  return (era * 146097 + yoe * 365 + Math.floor(yoe / 4) - Math.floor(yoe / 100) + doy - 719468) * 86400000;
}

function element(tag, attrs = {}, children = []) {
  return { tag, attrs, children };
}

function pointDescription(series, point, locale, labels, validPosition) {
  const x = point.label === undefined
    ? numberText(point.x, locale)
    : String(point.label);
  const values = labels
    ? [
      ...(finite(point.y) ? [`${labels[0]}: ${numberText(point.y, locale)}`] : []),
      ...(validPosition(point.position) ? [`${labels[1]}: ${numberText(point.position, locale)}`] : []),
    ].join(", ")
    : numberText(point.y, locale);
  return `${series.label}: ${x}, ${values}`;
}

function emptyChart(title, message = "") {
  return [element("div", { class: "team-chart team-chart--empty" }, [
    element("h3", { class: "team-chart__title" }, [title]),
    ...(message ? [element("p", {}, [message])] : []),
  ])];
}

function campaignChart(chart, title, locale, series, points, groupSize, labels, validPosition) {
  const left = 10, top = 10, width = 530, height = 280;
  const minX = Math.min(...points.map((point) => point.x));
  const maxX = Math.max(...points.map((point) => point.x));
  const slot = width / (maxX - minX + 1);
  const xAt = (x) => left + (x - minX + 0.5) * slot;
  const rankMax = groupSize ?? Math.max(1, ...points.filter((point) => validPosition(point.position)).map((point) => point.position));
  const rankAt = (rank) => top + (rank - 0.5) / rankMax * height;
  const maxPoints = finite(chart.pointsMax) && chart.pointsMax > 0
    ? Math.max(chart.pointsMax, ...points.filter((point) => finite(point.y)).map((point) => point.y))
    : Math.max(1, ...points.filter((point) => finite(point.y)).map((point) => point.y));
  const minPoints = Math.min(0, ...points.filter((point) => finite(point.y)).map((point) => point.y));
  const yAt = (value) => top + (maxPoints - value) / (maxPoints - minPoints) * height;
  const baseline = yAt(0);
  const children = [element("rect", {
    class: "team-chart__plot", x: left, y: top, width, height,
  })];
  if (groupSize !== null && Array.isArray(chart.zones)) {
    for (const zone of [...chart.zones].reverse()) {
      if (!Number.isInteger(zone?.first) || !Number.isInteger(zone?.last) ||
        zone.first < 1 || zone.last > groupSize || zone.first > zone.last ||
        typeof zone.color !== "string") continue;
      const role = ["champion", "qualify", "playoff", "promotion", "relegation"].includes(zone.color) ? zone.color : null;
      if (!role && !/^#[0-9a-fA-F]{6}$/.test(zone.color)) continue;
      children.push(element("rect", {
        class: `team-chart__zone zone-paint--${role || "hex"}`,
        x: left, y: rankAt(zone.first - 0.5), width,
        height: rankAt(zone.last + 0.5) - rankAt(zone.first - 0.5),
        ...(role ? {} : { fill: zone.color }),
        ...(typeof zone.name === "string" ? {"aria-label": zone.name} : {}),
      }));
    }
  }
  for (let rank = 1; rank <= rankMax; rank += 1) {
    const y = rankAt(rank);
    children.push(element("line", { class: "team-chart__grid", x1: left, y1: y, x2: left + width, y2: y }));
  }
  for (const match of [...new Set(points.map((point) => point.x))]) {
    const x = xAt(match);
    children.push(element("line", { class: "team-chart__grid", x1: x, y1: top, x2: x, y2: top + height }));
  }
  children.push(element("rect", { class: "team-chart__plot-border", x: left, y: top, width, height }));
  const observations = new Map();
  const tooltips = [];
  for (const entry of series) {
    for (const point of entry.points) {
      if (!finite(point.y) && !validPosition(point.position)) continue;
      const index = tooltips.length;
      const game = point.game || {};
      const name = (value) => typeof value === "string" && value ? value : "—";
      const score = (value) => Number.isInteger(value) && value >= 0 ? numberText(value, locale) : "—";
      const match = `${name(game.home)} ${score(game.home_score)} × ${score(game.away_score)} ${name(game.away)}`;
      const values = `${labels[0]}: ${finite(point.y) ? numberText(point.y, locale) : "—"}, ${labels[1]}: ${validPosition(point.position) ? numberText(point.position, locale) : "—"}`;
      const date = point.label === undefined ? numberText(point.x, locale) : String(point.label);
      observations.set(point, { index, accessible: `${entry.label}: ${date}, ${match}, ${values}` });
      tooltips.push(element("div", { class: `team-chart__tooltip team-chart__tooltip--${index}` }, [
        element("p", { class: "team-chart__tooltip-team" }, [entry.label]),
        element("p", { class: "team-chart__tooltip-match" }, [match]),
        element("p", { class: "team-chart__tooltip-values" }, [values]),
      ]));
    }
  }
  const linked = (point, markers, tabIndex = 0) => {
    const { index, accessible } = observations.get(point);
    const href = localHref(point.href);
    return element(href ? "a" : "g", {
      class: `team-chart__sample team-chart__sample--${index}${href ? " team-chart__link" : ""}`,
      ...(href ? { href, tabindex: tabIndex } : {}), "aria-label": accessible,
    }, markers);
  };
  const hit = (point, x, y) => element("circle", {
    class: "team-chart__hit", cx: x, cy: y, r: 8,
    ...(!localHref(point.href) ? { tabindex: 0, "aria-label": observations.get(point).accessible } : {}),
  });
  const positionGroups = [];
  for (let si = 0; si < series.length; si += 1) {
    const entry = series[si];
    const colorIndex = entry.role === "comparison" ? 2 : entry.role === "primary" ? 1 : si + 1;
    const bars = [];
    const marks = [];
    const barWidth = slot * (series.length > 1 ? 0.38 : 0.8);
    for (const point of entry.points.filter((point) => finite(point.y))) {
      const x = xAt(point.x) + (series.length > 1 ? (si === 0 ? -0.21 : 0.21) * slot : 0);
      const result = ["w", "d", "l"].includes(point.result) ? point.result : "unknown";
      const y = yAt(point.y);
      bars.push(linked(point, [element("rect", {
        class: `team-chart__bar team-chart__bar--${result}`, x: x - barWidth / 2,
        y: Math.min(y, baseline), width: barWidth, height: Math.abs(baseline - y),
      }), ...(!localHref(point.href) && !validPosition(point.position) ? [hit(point, x, y)] : [])],
      validPosition(point.position) ? -1 : 0));
    }
    let segment = [];
    const finishSegment = () => {
      if (segment.length > 1) marks.push(element("polyline", {
        class: "team-chart__line team-chart__line--position",
        points: segment.map((point) => `${xAt(point.x)},${rankAt(point.position)}`).join(" "),
      }));
      segment = [];
    };
    for (const point of entry.points) {
      if (validPosition(point.position)) segment.push(point);
      else finishSegment();
    }
    finishSegment();
    for (const point of entry.points.filter((point) => validPosition(point.position))) {
      marks.push(linked(point, [element("circle", {
        class: "team-chart__point team-chart__point--position",
        cx: xAt(point.x), cy: rankAt(point.position), r: 3,
      }), hit(point, xAt(point.x), rankAt(point.position))]));
    }
    children.push(element("g", { class: `team-chart__series team-chart__series--${colorIndex}`, "aria-label": entry.label }, bars));
    positionGroups.push(element("g", { class: `team-chart__positions team-chart__series--${colorIndex}`, "aria-label": entry.label }, marks));
  }
  children.push(...positionGroups);
  return [element("figure", { class: "team-chart team-chart--combined" }, [
    element("figcaption", { class: "team-chart__title" }, [title]),
    element("svg", { class: "team-chart__svg", viewBox: "0 0 550 300", role: "group", lang: locale, "aria-label": title }, children),
    ...tooltips,
    element("ul", { class: "team-chart__legend" }, series.map((entry, index) =>
      element("li", { class: `team-chart__legend--${entry.role === "comparison" ? 2 : entry.role === "primary" ? 1 : index + 1}` }, [entry.label]))),
  ])];
}

export default function render(value) {
  const [
    raw,
    title = "",
    locale = "en-GB",
    missing = "",
    metric = "",
    selectionFrom = "",
    selectionTo = "",
    invalidLabel = "",
    pointsLabel = "",
    positionLabel = "",
    rawContext = "",
  ] = String(value ?? "").split(SEP);
  if (!raw || !title) return [];

  let chart;
  try {
    chart = JSON.parse(raw);
    if (metric === "combined" && rawContext) {
      const context = JSON.parse(rawContext);
      if (context && typeof context === "object" && !Array.isArray(context)) {
        for (const key of ["groupSize", "zones", "pointsMax"]) {
          if (Object.hasOwn(context, key)) chart[key] = context[key];
        }
      }
    }
  } catch {
    return emptyChart(title, missing);
  }
  if (
    !chart || (chart.kind !== "line" && chart.kind !== "bars") ||
    !Array.isArray(chart.series)
  ) {
    return emptyChart(title, missing);
  }

  const positions = chart.kind === "line" && metric === "position";
  let selectionInvalid = false;
  let dateFrom = null;
  let dateTo = null;
  if (metric === "date") {
    dateFrom = isoDate(selectionFrom);
    dateTo = isoDate(selectionTo);
    selectionInvalid = Number.isNaN(dateFrom) || Number.isNaN(dateTo) ||
      (dateFrom !== null && dateTo !== null && dateFrom > dateTo);
  }
  const combined = chart.kind === "line" && metric === "combined";
  const inverted = positions || (!combined && chart.invert === true);
  const groupSize = Number.isInteger(chart.groupSize) && chart.groupSize >= 1
    ? chart.groupSize : null;
  const validPosition = (position) => Number.isInteger(position) && position >= 1 &&
    (groupSize === null || position <= groupSize);
  const right = RIGHT;
  const top = TOP;
  const plotWidth = SVG_W - LEFT - right;
  const plotHeight = SVG_H - top - BOTTOM;
  const series = chart.series.map((entry) => ({
    label: typeof entry?.label === "string" ? entry.label : "",
    role: entry?.role,
    points: Array.isArray(entry?.points)
      ? entry.points.map((point) =>
        positions ? { ...point, y: point?.position } : point
      )
        .filter((point) => finite(point?.x) && (combined || finite(point?.y)))
        .filter((point) =>
          metric !== "date" || selectionInvalid ||
          ((dateFrom === null || point.x >= dateFrom) &&
            (dateTo === null || point.x < dateTo + 86400000))
        )
      : [],
  })).filter((entry) => entry.points.some((point) => finite(point.y) || (combined && validPosition(point.position))));
  const points = series.flatMap((entry) => entry.points);
  if (points.length === 0) return emptyChart(title, missing);
  if (combined) return campaignChart(chart, title, locale, series, points, groupSize, [pointsLabel, positionLabel], validPosition);

  let xMin = Math.min(...points.map((point) => point.x));
  let xMax = Math.max(...points.map((point) => point.x));
  const firstX = xMin;
  const lastX = xMax;
  const values = points.filter((point) => finite(point.y)).map((point) => point.y);
  let yMin = finite(chart.yMin)
    ? chart.yMin
    : Math.min(...values);
  let yMax = finite(chart.yMax)
    ? chart.yMax
    : Math.max(...values);
  if (chart.kind === "bars") {
    yMin = Math.min(0, yMin);
    yMax = Math.max(0, yMax);
  }
  if (xMin === xMax) {
    xMin -= 1;
    xMax += 1;
  }
  if (yMin === yMax) {
    yMin -= 1;
    yMax += 1;
  }
  if (yMax < yMin) return emptyChart(title, missing);
  const xAt = (x) => LEFT + ((x - xMin) / (xMax - xMin)) * plotWidth;
  const xLabel = (x) => {
    for (const point of points) {
      if (point.x === x && typeof point.label === "string") {
        return String(point.label);
      }
    }
    return numberText(x, locale);
  };
  const yAt = (y) =>
    top +
    (inverted
      ? ((y - yMin) / (yMax - yMin)) * plotHeight
      : (1 - (y - yMin) / (yMax - yMin)) * plotHeight);

  const children = [element("title", {}, [title])];
  for (let tick = 0; tick <= 4; tick += 1) {
    const y = top + plotHeight * tick / 4;
    const valueAt = inverted
      ? yMin + (yMax - yMin) * tick / 4
      : yMax - (yMax - yMin) * tick / 4;
    children.push(element("line", {
      class: "team-chart__grid",
      x1: LEFT,
      y1: y,
      x2: SVG_W - right,
      y2: y,
    }));
    children.push(element("text", {
      class: "team-chart__axis-value",
      x: LEFT - 8,
      y: y + 4,
      "text-anchor": "end",
    }, [numberText(valueAt, locale)]));
  }
  children.push(element("line", {
    class: "team-chart__axis",
    x1: LEFT,
    y1: top,
    x2: LEFT,
    y2: top + plotHeight,
  }));
  children.push(element("line", {
    class: "team-chart__axis",
    x1: LEFT,
    y1: top + plotHeight,
    x2: SVG_W - right,
    y2: top + plotHeight,
  }));
  children.push(element("text", {
    class: "team-chart__axis-value",
    x: LEFT,
    y: SVG_H - 10,
    "text-anchor": "start",
  }, [xLabel(firstX)]));
  children.push(element("text", {
    class: "team-chart__axis-value",
    x: SVG_W - right,
    y: SVG_H - 10,
    "text-anchor": "end",
  }, [xLabel(lastX)]));


  for (let si = 0; si < series.length; si += 1) {
    const entry = series[si];
    const groupClass = `team-chart__series team-chart__series--${si + 1}`;
    const marks = [];
    if (chart.kind === "line" && entry.points.length > 1) {
      marks.push(element("polyline", {
        class: "team-chart__line",
        points: entry.points.map((point) => `${xAt(point.x)},${yAt(point.y)}`)
          .join(" "),
      }));
    }
    const spacing = entry.points.length > 1
      ? Math.min(
        ...entry.points.slice(1).map((point, index) =>
          Math.abs(xAt(point.x) - xAt(entry.points[index].x))
        ).filter((n) => n > 0),
      )
      : PLOT_W;
    const barWidth = Math.max(
      2,
      Math.min(28, (Number.isFinite(spacing) ? spacing : 24) * 0.62),
    );
    for (const point of entry.points) {
      const accessible = pointDescription(entry, point, locale);
      const x = xAt(point.x);
      const y = yAt(point.y);
      const marker = chart.kind === "bars"
        ? element("rect", {
          class: "team-chart__bar",
          x: x - barWidth / 2,
          y: Math.min(y, yAt(0)),
          width: barWidth,
          height: Math.max(1, Math.abs(yAt(0) - y)),
          title: accessible,
        }, [element("title", {}, [accessible])])
        : element("circle", {
          class: "team-chart__point",
          cx: x,
          cy: y,
          r: 4,
          title: accessible,
        }, [element("title", {}, [accessible])]);
      const href = localHref(point.href);
      marks.push(
        href
          ? element("a", {
            class: "team-chart__link",
            href,
            tabindex: 0,
            "aria-label": accessible,
            title: accessible,
          }, [marker])
          : marker,
      );
    }
    children.push(
      element("g", { class: groupClass, "aria-label": entry.label }, marks),
    );
  }

  const feedback = selectionInvalid ? invalidLabel : null;

  return [element("figure", { class: "team-chart" }, [
    element("figcaption", { class: "team-chart__title" }, [title]),
    element("svg", {
      class: "team-chart__svg",
      viewBox: `0 0 ${SVG_W} ${SVG_H}`,
      role: "group",
      lang: locale,
      "aria-label": title,
    }, children),
    element(
      "ul",
      { class: "team-chart__legend" },
      series.map((item, index) =>
        element("li", { class: `team-chart__legend--${index + 1}` }, [
          item.label,
        ])
      ),
    ),
    ...(feedback
      ? [element("p", {
        class: `team-chart__selection${
          selectionInvalid ? " team-chart__selection--invalid" : ""
        }`,
      }, [feedback])]
      : []),
  ])];
}

render;
