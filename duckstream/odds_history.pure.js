import { plan as chances } from "./chances.pure.js";

const HISTORICAL_ODDS_FIELDS = [
  "team_odds",
  ["rare_position_estimates", null, null, "reachability"],
];

export const plan = ({ requests }, seed) => {
  return requests.flatMap(({ payload }) =>
    chances(JSON.parse(payload), seed).map((job) => ({
      ...job,
      select: HISTORICAL_ODDS_FIELDS,
    }))
  );
};

export const finish = ({ requests }, responses, emit, start = 0) => {
  if (responses.length !== requests.length) throw new Error("missing historical odds response");
  const collected = emit ? null : [];
  let offset = 0;
  for (let index = 0; index < requests.length; index++) {
    const { day, captured_at, payload } = requests[index];
    const inputs = JSON.parse(payload);
    const [group] = inputs.groups;
    const memberCount = inputs.members.length;
    const requestRows = memberCount * memberCount;
    const teams = [...new Set([
      ...inputs.members.map((member) => member.team_id),
      ...inputs.games.flatMap((game) => [game.home_id, game.away_id]),
    ])].sort();
    const teamNumber = new Map(teams.map((id, i) => [id, i + 1]));
    const response = responses[index];
    if (start <= offset) {
      for (const { team_id } of inputs.members) {
        const team = teamNumber.get(team_id);
        const positions = response?.team_odds?.[team]?.Pos;
        if (!Array.isArray(positions) || positions.length !== memberCount ||
          positions.some((value) => !Number.isFinite(value) || value < 0 || value > 100) ||
          Math.abs(positions.reduce((sum, value) => sum + value, 0) - 100) > 0.05) {
          throw new Error(`invalid historical probabilities for ${team_id} in ${group.id} on ${day}`);
        }
      }
    }
    if (start >= offset + requestRows) {
      offset += requestRows;
      continue;
    }
    const localStart = Math.max(0, start - offset);
    const firstMember = memberCount > 0 ? Math.floor(localStart / memberCount) : 0;
    const firstPos = memberCount > 0 ? localStart % memberCount : 0;
    for (let m = firstMember; m < memberCount; m++) {
      const { team_id } = inputs.members[m];
      const team = teamNumber.get(team_id);
      const positions = response.team_odds[team].Pos;
      const estimates = response?.rare_position_estimates?.[team];
      for (let position = m === firstMember ? firstPos : 0; position < memberCount; position++) {
        const percent = positions[position];
        const row = {
          id: `${group.id}:${team_id}:${day}:${position + 1}`,
          group_id: group.id,
          team_id,
          recorded_on: day,
          captured_at,
          position: position + 1,
          percent,
          impossible: percent === 0 && estimates?.[position]?.reachability === "impossible",
        };
        if (emit) {
          if (emit(row) === false) return { odds_history_result: [] };
        } else {
          collected.push(row);
        }
      }
    }
    offset += requestRows;
  }
  return { odds_history_result: collected ?? [] };
};
