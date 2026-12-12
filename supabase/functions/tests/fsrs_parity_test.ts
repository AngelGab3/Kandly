import { assertEquals, assertLessOrEqual } from "jsr:@std/assert@1";
import {
  type FsrsCardState,
  type FsrsRating,
  FsrsStateCode,
  scheduleFsrsReview,
} from "../_shared/fsrs.ts";

interface ParityStep {
  rating: FsrsRating;
  review_datetime: string;
  expected: {
    state: number;
    step: number | null;
    stability: number;
    difficulty: number;
    reps: number;
    lapses: number;
    elapsed_days: number;
    scheduled_days: number;
    due: string;
    last_review: string;
  };
}

interface ParitySequence {
  name: string;
  desired_retention: number;
  initial_due: string;
  steps: ParityStep[];
}

const vectorsUrl = new URL("../../../shared/fsrs_parity_vectors.json", import.meta.url);
const vectors = JSON.parse(await Deno.readTextFile(vectorsUrl)) as {
  sequences: ParitySequence[];
};

for (const seq of vectors.sequences) {
  Deno.test(`FSRS parity: ${seq.name}`, () => {
    let current: Partial<FsrsCardState> = {
      card_id: 0,
      state: FsrsStateCode.Learning,
      step: 0,
      stability: null,
      difficulty: null,
      due: seq.initial_due,
      last_review: null,
      reps: 0,
      lapses: 0,
    };

    for (let i = 0; i < seq.steps.length; i++) {
      const step = seq.steps[i];
      const result = scheduleFsrsReview(
        current,
        step.rating,
        step.review_datetime,
        seq.desired_retention,
      );

      assertEquals(result.state, step.expected.state, `${seq.name} step ${i} state`);
      assertEquals(result.step, step.expected.step, `${seq.name} step ${i} step`);
      assertEquals(result.reps, step.expected.reps, `${seq.name} step ${i} reps`);
      assertEquals(result.lapses, step.expected.lapses, `${seq.name} step ${i} lapses`);
      assertEquals(result.elapsed_days, step.expected.elapsed_days);
      assertEquals(result.scheduled_days, step.expected.scheduled_days);

      assertLessOrEqual(Math.abs(result.stability - step.expected.stability), 1e-6);
      assertLessOrEqual(Math.abs(result.difficulty - step.expected.difficulty), 1e-6);

      assertEquals(
        new Date(result.due).getTime(),
        new Date(step.expected.due).getTime(),
        `${seq.name} step ${i} due`,
      );
      assertEquals(
        new Date(result.last_review).getTime(),
        new Date(step.expected.last_review).getTime(),
        `${seq.name} step ${i} last_review`,
      );

      current = {
        card_id: 0,
        state: result.state,
        step: result.step,
        stability: result.stability,
        difficulty: result.difficulty,
        due: result.due,
        last_review: result.last_review,
        reps: result.reps,
        lapses: result.lapses,
      };
    }
  });
}
