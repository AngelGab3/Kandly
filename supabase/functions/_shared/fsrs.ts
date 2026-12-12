// Pure TypeScript FSRS scheduler (21-parameter FSRS v5/v6 default weights)
// Uses erasable TypeScript syntax compatible with Deno (Supabase) and Node 22+.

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
  state: number; // 1=Learning, 2=Review, 3=Relearning
  step: number;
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
  step: number;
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
const MS_PER_DAY = 86_400_000;

function clamp(val: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, val));
}

function initialStability(rating: FsrsRating, w: readonly number[]): number {
  return Math.max(0.01, w[rating - 1]);
}

function initialDifficulty(rating: FsrsRating, w: readonly number[]): number {
  const d0 = w[4] - Math.exp(w[5] * (rating - 1)) + 1;
  return clamp(d0, 1.0, 10.0);
}

function nextDifficulty(d: number, rating: FsrsRating, w: readonly number[]): number {
  const deltaD = -w[6] * (rating - 3);
  const dPrime = d + deltaD * ((10 - d) / 9);
  const target = initialDifficulty(4, w);
  return clamp(w[7] * target + (1 - w[7]) * dPrime, 1.0, 10.0);
}

function forgettingCurve(elapsedDays: number, stability: number, w: readonly number[]): number {
  const decay = -w[20];
  const factor = Math.pow(0.9, 1 / decay) - 1;
  return Math.pow(1 + (factor * elapsedDays) / Math.max(0.01, stability), decay);
}

function nextIntervalDays(stability: number, desiredRetention: number, w: readonly number[]): number {
  const decay = -w[20];
  const factor = Math.pow(0.9, 1 / decay) - 1;
  const raw = (stability / factor) * (Math.pow(desiredRetention, 1 / decay) - 1);
  return clamp(Math.round(raw), 1, MAX_INTERVAL_DAYS);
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
  const sInc =
    Math.exp(w[8]) *
    (11 - d) *
    Math.pow(Math.max(0.01, s), -w[9]) *
    (Math.exp((1 - r) * w[10]) - 1) *
    hardPenalty *
    easyBonus;
  return Math.max(0.01, s * (1 + sInc));
}

function stabilityAfterForget(d: number, s: number, r: number, w: readonly number[]): number {
  const sFail =
    w[11] *
    Math.pow(d, -w[12]) *
    (Math.pow(Math.max(0.01, s) + 1, w[13]) - 1) *
    Math.exp((1 - r) * w[14]);
  return clamp(sFail, 0.01, s);
}

function shortTermStability(s: number, rating: FsrsRating, w: readonly number[]): number {
  let inc = Math.exp(w[17] * (rating - 3 + w[18])) * Math.pow(Math.max(0.01, s), -w[19]);
  if (rating === 3 || rating === 4) {
    inc = Math.max(inc, 1.0);
  }
  return Math.max(0.01, s * inc);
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
  const elapsedDays = lastReviewDate
    ? Math.max(0, Math.round((now.getTime() - lastReviewDate.getTime()) / MS_PER_DAY))
    : 0;

  let nextState: number = prevState;
  let nextStep = prevStep;
  let s = current?.stability ?? null;
  let d = current?.difficulty ?? null;
  let scheduledDays = 0;
  let nextDueMs = now.getTime();
  let lapses = prevLapses;

  if (s === null || d === null) {
    s = initialStability(rating, w);
    d = initialDifficulty(rating, w);
  } else if (prevState === FsrsStateCode.Learning || prevState === FsrsStateCode.Relearning) {
    s = shortTermStability(s, rating, w);
    d = nextDifficulty(d, rating, w);
  } else {
    const r = forgettingCurve(elapsedDays, s, w);
    s = rating === 1 ? stabilityAfterForget(d, s, r, w) : stabilityAfterRecall(d, s, r, rating, w);
    d = nextDifficulty(d, rating, w);
  }

  if (prevState === FsrsStateCode.Learning || prevState === FsrsStateCode.Relearning) {
    const steps = prevState === FsrsStateCode.Learning ? LEARNING_STEPS_SECONDS : RELEARNING_STEPS_SECONDS;
    if (rating === 1) {
      nextStep = 0;
      nextDueMs = now.getTime() + steps[0] * 1000;
    } else if (rating === 2) {
      nextStep = prevStep;
      const stepSec = steps[Math.min(prevStep, steps.length - 1)];
      nextDueMs = now.getTime() + stepSec * 1000;
    } else if (rating === 3) {
      if (prevStep + 1 < steps.length) {
        nextStep = prevStep + 1;
        nextDueMs = now.getTime() + steps[nextStep] * 1000;
      } else {
        nextState = FsrsStateCode.Review;
        nextStep = 0;
        scheduledDays = nextIntervalDays(s, desiredRetention, w);
        nextDueMs = now.getTime() + scheduledDays * MS_PER_DAY;
      }
    } else {
      nextState = FsrsStateCode.Review;
      nextStep = 0;
      scheduledDays = nextIntervalDays(s, desiredRetention, w);
      nextDueMs = now.getTime() + scheduledDays * MS_PER_DAY;
    }
  } else {
    if (rating === 1) {
      lapses += 1;
      nextState = FsrsStateCode.Relearning;
      nextStep = 0;
      nextDueMs = now.getTime() + RELEARNING_STEPS_SECONDS[0] * 1000;
    } else {
      nextState = FsrsStateCode.Review;
      nextStep = 0;
      scheduledDays = nextIntervalDays(s, desiredRetention, w);
      nextDueMs = now.getTime() + scheduledDays * MS_PER_DAY;
    }
  }

  const dueIso = new Date(nextDueMs).toISOString();
  const lastReviewIso = now.toISOString();
  const reps = prevReps + 1;

  return {
    state_json: {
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
