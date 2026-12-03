({ context }) => {
  const view = context.rows.view?.[0];
  if (!view) return { updates: [] };
  const rows = context.items;
  const series = [];
  for (const teamId of [view.team_id, view.compare_id]) {
    if (series.some((item) => item.id === teamId)) continue;
    const own = rows.filter((row) => row.team_id === teamId);
    if (!own.length) continue;
    series.push({ id: teamId, role: teamId === view.team_id ? 'primary' : 'comparison', label: own[0].team?.name || teamId, points: own.map((row) => ({ x: row.sequence, y: row.points, position: row.position, result: row.result, label: row.day, href: row.game?.slug ? `${view.game_prefix}${row.game.slug}` : null, game: {home: row.game?.home?.name ?? null, away: row.game?.away?.name ?? null, home_score: row.game?.home_score ?? null, away_score: row.game?.away_score ?? null} })) });
  }
  const series_json = JSON.stringify({kind: 'line', invert: false, series});
  return { updates: series_json === view.series_json ? [] : [{op:'patch',entity:'team_chart_state',id:view.id,row:{series_json}}] };
}
