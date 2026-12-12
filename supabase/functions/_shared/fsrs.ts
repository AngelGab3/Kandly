// Pure TypeScript FSRS scheduler (21-parameter FSRS v5/v6 default weights)
// Parity-aligned with py-fsrs v6 (enable_fuzzing=false) for Deno and Node 22+.

export const FsrsStateCode = {
  Learning: 1,
  Review: 2,
  Relearning: 3,
} as const;

export const FsrsRatingCode = {
  Again: 1,
  Hard: 2,
  Good: 3,
  Easy: 4,
} as const;

export type FsrsRating = 1 | 2 | 3 | 4;

export interface FsrsCardState {
  card_id?: number;
  state: number; // 1=Learning, 2=Review, 3=Relearning
  step: number | null;
  stability: number | null;
  difficulty: number | null;
  due: string;
  last_review: string | null;
  reps: number;
  lapses: number;
}

export interface FsrsScheduleResult {
  state_json: Record<string, unknown>;
  state: number;
  step: number | null;
  stability: number;
  difficulty: number;
  scheduled_days: number;
  elapsed_days: number;
  reps: number;
  lapses: number;
  due: string;
  last_review: string;
}

// Default FSRS-5/6 21-parameter vector matching py-fsrs defaults
export const DEFAULT_FSRS_WEIGHTS: readonly number[] = [
  0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194, 0.001, 1.8722,
  0.1666, 0.796, 1.4835, 0.0614, 0.2629, 1.6483, 0.6014, 1.8729, 0.5425,
  0.0912, 0.0658, 0.1542,
];

const LEARNING_STEPS_SECONDS = [60, 600];
const RELEARNING_STEPS_SECONDS = [600];
const MAX_INTERVAL_DAYS = 36500;
const STABILITY_MIN = 0.001;
const MIN_DIFFICULTY = 1.0;
const MAX_DIFFICULTY = 10.0;
const MS_PER_DAY = 86_400_000;

function clamp(val: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, val));
}

function clampStability(stability: number): number {
  return Math.max(STABILITY_MIN, stability);
}

function clampDifficulty(difficulty: number): number {
  return clamp(difficulty, MIN_DIFFICULTY, MAX_DIFFICULTY);
}

// Match Python 3 round-half-to-even for deterministic parity on .5 ties
function roundHalfToEven(n: number): number {
  const floorVal = Math.floor(n);
  const diff = n - floorVal;
  if (diff > 0.5) return floorVal + 1;
  if (diff < 0.5) return floorVal;
  return floorVal % 2 === 0 ? floorVal : floorVal + 1;
}

function initialStability(rating: FsrsRating, w: readonly number[]): number {
  return clampStability(w[rating - 1]);
}

function initialDifficulty(
  rating: FsrsRating,
  w: readonly number[],
  shouldClamp = true,
): number {
  const d0 = w[4] - Math.exp(w[5] * (rating - 1)) + 1;
  return shouldClamp ? clampDifficulty(d0) : d0;
}

function nextDifficulty(d: number, rating: FsrsRating, w: readonly number[]): number {
  // py-fsrs intentionally uses clamp=False for the Easy mean-reversion anchor
  const arg1 = initialDifficulty(4, w, false);
  const deltaD = -(w[6] * (rating - 3));
  const arg2 = d + ((10.0 - d) * deltaD) / 9.0;
  return clampDifficulty(w[7] * arg1 + (1 - w[7]) * arg2);
}

function forgettingCurve(elapsedDays: number, stability: number, w: readonly number[]): number {
  const decay = -w[20];
  const factor = Math.pow(0.9, 1 / decay) - 1;
  return Math.pow(1 + (factor * elapsedDays) / stability, decay);
}

function nextIntervalDays(stability: number, desiredRetention: number, w: readonly number[]): number {
  const decay = -w[20];
  const factor = Math.pow(0.9, 1 / decay) - 1;
  const raw = (stability / factor) * (Math.pow(desiredRetention, 1 / decay) - 1);
  return clamp(roundHalfToEven(raw), 1, MAX_INTERVAL_DAYS);
}

function stabilityAfterRecall(
  d: number,
  s: number,
  r: number,
  rating: FsrsRating,
  w: readonly number[],
): number {
  const hardPenalty = rating === 2 ? w[15] : 1;
  const easyBonus = rating === 4 ? w[16] : 1;
  const nextS =
    s *
    (1 +
      Math.exp(w[8]) *
        (11 - d) *
        Math.pow(s, -w[9]) *
        (Math.exp((1 - r) * w[10]) - 1) *
        hardPenalty *
        easyBonus);
  return clampStability(nextS);
}

function stabilityAfterForget(d: number, s: number, r: number, w: readonly number[]): number {
  const longTerm =
    w[11] *
    Math.pow(d, -w[12]) *
    (Math.pow(s + 1, w[13]) - 1) *
    Math.exp((1 - r) * w[14]);
  const shortTerm = s / Math.exp(w[17] * w[18]);
  return clampStability(Math.min(longTerm, shortTerm));
}

function shortTermStability(s: number, rating: FsrsRating, w: readonly number[]): number {
  let inc = Math.exp(w[17] * (rating - 3 + w[18])) * Math.pow(s, -w[19]);
  if (rating === 2 || rating === 3 || rating === 4) {
    inc = Math.max(inc, 1.0);
  }
  return clampStability(s * inc);
}

export function scheduleFsrsReview(
  current: Partial<FsrsCardState> | null | undefined,
  rating: FsrsRating,
  nowIso?: string,
  desiredRetention = 0.9,
): FsrsScheduleResult {
  const w = DEFAULT_FSRS_WEIGHTS;
  const now = nowIso ? new Date(nowIso) : new Date();
  const prevState = current?.state ?? FsrsStateCode.Learning;
  const prevStep = current?.step ?? 0;
  const prevReps = current?.reps ?? 0;
  const prevLapses = current?.lapses ?? 0;
  const lastReviewDate = current?.last_review ? new Date(current.last_review) : null;
  const daysSinceLastReview = lastReviewDate
    ? Math.floor((now.getTime() - lastReviewDate.getTime()) / MS_PER_DAY)
    : null;
  const elapsedDays = daysSinceLastReview !== null ? Math.max(0, daysSinceLastReview) : 0;

  let nextState: number = prevState;
  let nextStep: number | null = current?.step ?? 0;
  let s = current?.stability ?? null;
  let d = current?.difficulty ?? null;
  let scheduledDays = 0;
  let nextDueMs = now.getTime();
  let lapses = prevLapses;

  if (prevState === FsrsStateCode.Learning) {
    if (s === null || d === null) {
      s = initialStability(rating, w);
      d = initialDifficulty(rating, w, true);
    } else if (daysSinceLastReview !== null && daysSinceLastReview < 1) {
      s = shortTermStability(s, rating, w);
      d = nextDifficulty(d, rating, w);
    } else {
      const r = forgettingCurve(elapsedDays, s, w);
      s = rating === 1 ? stabilityAfterForget(d, s, r, w) : stabilityAfterRecall(d, s, r, rating, w);
      d = nextDifficulty(d, rating, w);
    }

    if (rating === 1) {
      nextStep = 0;
      nextDueMs = now.getTime() + LEARNING_STEPS_SECONDS[0] * 1000;
    } else if (rating === 2) {
      nextStep = prevStep;
      const stepSec =
        prevStep === 0 && LEARNING_STEPS_SECONDS.length >= 2
          ? (LEARNING_STEPS_SECONDS[0] + LEARNING_STEPS_SECONDS[1]) / 2
          : LEARNING_STEPS_SECONDS[Math.min(prevStep, LEARNING_STEPS_SECONDS.length - 1)];
      nextDueMs = now.getTime() + stepSec * 1000;
    } else if (rating === 3) {
      if (prevStep + 1 < LEARNING_STEPS_SECONDS.length) {
        nextStep = prevStep + 1;
        nextDueMs = now.getTime() + LEARNING_STEPS_SECONDS[nextStep] * 1000;
      } else {
        nextState = FsrsStateCode.Review;
        nextStep = null;
        scheduledDays = nextIntervalDays(s, desiredRetention, w);
        nextDueMs = now.getTime() + scheduledDays * MS_PER_DAY;
      }
    } else {
      nextState = FsrsStateCode.Review;
      nextStep = null;
      scheduledDays = nextIntervalDays(s, desiredRetention, w);
      nextDueMs = now.getTime() + scheduledDays * MS_PER_DAY;
    }
  } else if (prevState === FsrsStateCode.Review) {
    const baseS = s ?? initialStability(rating, w);
    const baseD = d ?? initialDifficulty(rating, w, true);
    if (daysSinceLastReview !== null && daysSinceLastReview < 1) {
      s = shortTermStability(baseS, rating, w);
    } else {
      const r = forgettingCurve(elapsedDays, baseS, w);
      s = rating === 1
        ? stabilityAfterForget(baseD, baseS, r, w)
        : stabilityAfterRecall(baseD, baseS, r, rating, w);
    }
    d = nextDifficulty(baseD, rating, w);

    if (rating === 1) {
      lapses += 1;
      nextState = FsrsStateCode.Relearning;
      nextStep = 0;
      nextDueMs = now.getTime() + RELEARNING_STEPS_SECONDS[0] * 1000;
    } else {
      nextState = FsrsStateCode.Review;
      nextStep = null;
      scheduledDays = nextIntervalDays(s, desiredRetention, w);
      nextDueMs = now.getTime() + scheduledDays * MS_PER_DAY;
    }
  } else {
    // Relearning
    const baseS = s ?? initialStability(rating, w);
    const baseD = d ?? initialDifficulty(rating, w, true);
    if (daysSinceLastReview !== null && daysSinceLastReview < 1) {
      s = shortTermStability(baseS, rating, w);
    } else {
      const r = forgettingCurve(elapsedDays, baseS, w);
      s = rating === 1
        ? stabilityAfterForget(baseD, baseS, r, w)
        : stabilityAfterRecall(baseD, baseS, r, rating, w);
    }
    d = nextDifficulty(baseD, rating, w);

    if (rating === 1) {
      nextStep = 0;
      nextDueMs = now.getTime() + RELEARNING_STEPS_SECONDS[0] * 1000;
    } else if (rating === 2) {
      nextStep = prevStep;
      const stepSec =
        prevStep === 0 && RELEARNING_STEPS_SECONDS.length === 1
          ? RELEARNING_STEPS_SECONDS[0] * 1.5
          : RELEARNING_STEPS_SECONDS[Math.min(prevStep, RELEARNING_STEPS_SECONDS.length - 1)];
      nextDueMs = now.getTime() + stepSec * 1000;
    } else if (rating === 3) {
      if (prevStep + 1 < RELEARNING_STEPS_SECONDS.length) {
        nextStep = prevStep + 1;
        nextDueMs = now.getTime() + RELEARNING_STEPS_SECONDS[nextStep] * 1000;
      } else {
        nextState = FsrsStateCode.Review;
        nextStep = null;
        scheduledDays = nextIntervalDays(s, desiredRetention, w);
        nextDueMs = now.getTime() + scheduledDays * MS_PER_DAY;
      }
    } else {
      nextState = FsrsStateCode.Review;
      nextStep = null;
      scheduledDays = nextIntervalDays(s, desiredRetention, w);
      nextDueMs = now.getTime() + scheduledDays * MS_PER_DAY;
    }
  }

  const dueIso = new Date(nextDueMs).toISOString();
  const lastReviewIso = now.toISOString();
  const reps = prevReps + 1;
  const cardId = typeof current?.card_id === "number" ? current.card_id : 0;

  return {
    state_json: {
      card_id: cardId,
      state: nextState,
      step: nextStep,
      stability: s,
      difficulty: d,
      due: dueIso,
      last_review: lastReviewIso,
    },
    state: nextState,
    step: nextStep,
    stability: s,
    difficulty: d,
    scheduled_days: scheduledDays,
    elapsed_days: elapsedDays,
    reps,
    lapses,
    due: dueIso,
    last_review: lastReviewIso,
  };
}
