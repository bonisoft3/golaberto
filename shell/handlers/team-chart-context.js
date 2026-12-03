({ context }) => {
  const view = context.rows.view?.[0];
  if (!view) return {updates: []};
  const zones = (context.rows.zones || []).map(({name,first,last,color}) => ({name,first,last,color}));
  const pointsMax = Math.max(0, ...(context.rows.standings || []).map(row => row.points)) + 1;
  const context_json = JSON.stringify({groupSize: context.rows.memberships?.length || 0, zones, pointsMax});
  return {updates: context_json === view.context_json ? [] : [{op:'patch',entity:'team_chart_state',id:view.id,row:{context_json}}]};
}
