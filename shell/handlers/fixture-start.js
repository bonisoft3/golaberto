({ context, event }) => {
  const stored = context.rows.stored?.[0];
  const row = stored ?? context.items[0];
  if (!row || stored?.since) return { updates: [] };
  // A week's margin outweighs any zone's offset and any daylight shift.
  const parts = new Intl.DateTimeFormat("en-US-u-ca-iso8601-nu-latn", {
    timeZone: context.timeZone, year: "numeric", month: "2-digit", day: "2-digit",
  }).formatToParts(event.at - 7 * 86400000);
  const part = (type) => parts.find((p) => p.type === type).value;
  const since = `${part("year")}-${part("month")}-${part("day")}`;
  const days = context.rows.days ?? [];
  const first = days.find((d) => d.day >= since);
  const last = days[days.length - 1];
  const origin = first ? first.games_before : last ? last.games_before + last.games : 0;
  const { id, ...rest } = row;
  return { updates: [{ op: "put", entity: "archive_page", id, row: {
    ...rest, since, page_origin: origin, offset: origin, next_offset: origin + 40, page: Math.ceil(origin / 40) + 1, page_size: 40,
  } }] };
}
