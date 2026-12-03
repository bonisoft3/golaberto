export interface TeamPrior {
  id: number;
  offense: number;
  defense: number;
  team: number;
}

export interface SpiRating {
  Id: number;
  Offense: number;
  Defense: number;
  Team: number;
}

export interface HistoricalRating {
  team_id: number;
  off_rating: number;
  def_rating: number;
  rating: number;
  measure_date: string;
}

export interface HistoricCheckpoint {
  lastTimestamp: number | null;
  lastOrdinal: number;
  complete: boolean;
  ratings: readonly TeamPrior[];
}

export interface HistoricDay {
  ordinal: number;
  timestamp: number;
  last: boolean;
}

const DAY_SECONDS = 86400;
export const HISTORIC_WARMUP_SECONDS = 4 * 52 * 7 * DAY_SECONDS;
const FOUR_YEAR_WINDOW_SECONDS = 4 * 365 * DAY_SECONDS;

/** Select games in their original order, including both window boundaries. */
export interface HistoricWindow {
  minimumTimestamp: number;
  throughOrdinal: number;
}

export type FitHistoric = (
  window: HistoricWindow,
  ratings: readonly TeamPrior[],
) => Promise<Record<string, SpiRating | null>>;

export function initialHistoric(
  ratings: readonly TeamPrior[],
): HistoricCheckpoint {
  const ids = new Set<number>();
  for (const r of ratings) {
    if (
      !Number.isSafeInteger(r.id) || ids.has(r.id) ||
      ![r.offense, r.defense, r.team].every(Number.isFinite)
    ) {
      throw new Error("invalid initial historic ratings");
    }
    ids.add(r.id);
  }
  return {
    lastTimestamp: null,
    lastOrdinal: -1,
    complete: false,
    ratings: ratings.map((r) => ({ ...r })).sort((a, b) => a.id - b.id),
  };
}

/** Persist rows and checkpoint together against the same immutable input snapshot. */
export async function advanceHistoric(
  previous: HistoricCheckpoint,
  day: HistoricDay,
  fit: FitHistoric,
): Promise<{ checkpoint: HistoricCheckpoint; rows: HistoricalRating[] }> {
  if (
    previous.complete || !Number.isSafeInteger(day.ordinal) ||
    day.ordinal <= previous.lastOrdinal ||
    !Number.isSafeInteger(day.timestamp) ||
    !Number.isFinite(new Date(day.timestamp * 1000).getTime()) ||
    (previous.lastTimestamp !== null &&
      Math.floor(day.timestamp / DAY_SECONDS) <=
        Math.floor(previous.lastTimestamp / DAY_SECONDS))
  ) {
    throw new Error("historic fits must continue in UTC day and ordinal order");
  }
  const result = await fit({
    minimumTimestamp: day.timestamp - FOUR_YEAR_WINDOW_SECONDS,
    throughOrdinal: day.ordinal,
  }, previous.ratings.map((r) => ({ ...r })));
  if (Object.keys(result).length !== previous.ratings.length) {
    throw new Error("SPI returned different historic team IDs");
  }
  const rows: HistoricalRating[] = [];
  const date = new Date(day.timestamp * 1000).toISOString().slice(0, 10);
  const ratings = previous.ratings.map(({ id }) => {
    if (!Object.hasOwn(result, id)) {
      throw new Error("SPI returned different historic team IDs");
    }
    const r = result[id];
    // SPI initializes absent priors to zero; its request cannot encode None.
    if (r === null) return { id, offense: 0, defense: 0, team: 0 };
    if (r.Id !== id || ![r.Offense, r.Defense, r.Team].every(Number.isFinite)) {
      throw new Error("SPI returned invalid historic ratings");
    }
    if (r.Team !== 0) {
      rows.push({
        team_id: id,
        off_rating: r.Offense,
        def_rating: r.Defense,
        rating: r.Team,
        measure_date: date,
      });
    }
    return { id, offense: r.Offense, defense: r.Defense, team: r.Team };
  });
  return {
    checkpoint: {
      lastTimestamp: day.timestamp,
      lastOrdinal: day.ordinal,
      complete: day.last,
      ratings,
    },
    rows,
  };
}
