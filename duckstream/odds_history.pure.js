import { plan as chances } from "./chances.pure.js";

export const plan = ({ requests }, seed) => {
  return requests.flatMap(({ payload }) => chances(JSON.parse(payload), seed));
};

export const finish = ({ requests }, responses) => {
  if (responses.length !== requests.length) throw new Error("missing historical odds response");
  return {
    odds_history_result: requests.flatMap(({ day, captured_at, payload }, index) => {
      const inputs = JSON.parse(payload);
      const [group] = inputs.groups;
      const teams = [...new Set([
        ...inputs.members.map((member) => member.team_id),
        ...inputs.games.flatMap((game) => [game.home_id, game.away_id]),
      ])].sort();
      const response = responses[index];
      return inputs.members.flatMap(({ team_id }) => {
        const team = teams.indexOf(team_id) + 1;
        const positions = response?.team_odds?.[team]?.Pos;
        const estimates = response?.rare_position_estimates?.[team];
        if (!Array.isArray(positions) || positions.length !== inputs.members.length ||
          positions.some((value) => !Number.isFinite(value) || value < 0 || value > 100) ||
          Math.abs(positions.reduce((sum, value) => sum + value, 0) - 100) > 0.05) {
          throw new Error(`invalid historical probabilities for ${team_id} in ${group.id} on ${day}`);
        }
        return positions.map((percent, position) => ({
          id: `${group.id}:${team_id}:${day}:${position + 1}`,
          group_id: group.id,
          team_id,
          recorded_on: day,
          captured_at,
          position: position + 1,
          percent,
          impossible: percent === 0 && estimates?.[position]?.reachability === "impossible",
        }));
      });
    }),
  };
};
