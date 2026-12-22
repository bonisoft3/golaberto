({ context }) => {
  const stored = context.rows.view?.[0];
  const seed = context.items.find(row => typeof row.id === 'string' && row.id.includes(':') && row.group_id && row.team_id);
  const view = stored || seed;
  if (!view) return {updates: []};
  const source = context.rows.source?.[0];
  if (!source) return {updates: []};
  const {positions = [], zones = []} = JSON.parse(source.current_json);
  const current_json = JSON.stringify({positions,zones});
  const position_numbers = positions.map(row => row.position).sort((a,b) => a-b);
  const position_last = Math.max(0,...position_numbers);
  const position_number = position_numbers.includes(view.position_number) ? view.position_number : positions.find(row => row.current)?.position ?? positions[0]?.position ?? -1;
  const table_mode = view.table_mode === 'history' ? 'history' : 'current';
  const series_json = source.series_json;
  const payload = JSON.parse(series_json);
  const count = payload.snapshots?.length ?? 0;
  const history_zones = payload.zones ?? [];
  const snapshot_last = Math.min(359,Math.max(0,count-1));
  // A reader on the latest day stays on the latest day as captures arrive.
  const follows = !stored || view.snapshot_index < 0 || view.snapshot_index >= view.snapshot_last;
  const snapshot_index = count ? (follows ? snapshot_last : Math.min(view.snapshot_index,snapshot_last)) : -1;
  const zone_id = history_zones.some(zone => zone.id === view.zone_id) ? view.zone_id : '*';
  const patch = {current_json,position_numbers,position_last,position_number,table_mode,series_json,snapshot_last,snapshot_index,zone_id};
  if (stored) {
    if (Object.entries(patch).every(([key,value]) => key === "position_numbers" ? JSON.stringify(stored[key]) === JSON.stringify(value) : stored[key] === value)) return {updates: []};
    return {updates:[{op:'patch',entity:'team_odds_progress_state',id:view.id,row:patch}]};
  }
  return {updates:[{op:'put',entity:'team_odds_progress_state',id:view.id,row:{group_id:view.group_id,team_id:view.team_id,state:'viewing',pointer_x:1000,range_from:'',range_to:'',...patch}}]};
}
