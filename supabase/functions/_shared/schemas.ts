import { z } from "jsr:@zod/zod@^4";

export const ConfidenceLevelSchema = z.union([z.literal(1), z.literal(2), z.literal(3)]);
export const FsrsRatingSchema = z.union([
  z.literal(1),
  z.literal(2),
  z.literal(3),
  z.literal(4),
]);

export const EvaluateRequestSchema = z
  .object({
    action: z.enum(["evaluate", "override_rating"]).default("evaluate"),
    card_id: z.string().uuid(),
    confidence_level: ConfidenceLevelSchema.optional(),
    attempt_count: z.union([z.literal(1), z.literal(2)]).default(1),
    student_text: z.string().optional().default(""),
    scratchpad_latex: z.string().optional().default(""),
    audio_base64: z.string().optional(),
    audio_mime_type: z.string().optional().default("audio/webm"),
    prior_socratic_question: z.string().nullable().optional(),
    override_rating: FsrsRatingSchema.optional(),
    review_log_id: z.string().uuid().optional(),
  })
  .superRefine((val, ctx) => {
    if (val.action === "override_rating") {
      if (val.override_rating === undefined) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          message: "override_rating is required when action is 'override_rating'",
          path: ["override_rating"],
        });
      }
      return;
    }

    if (val.confidence_level === undefined) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: "confidence_level (1..3) is required for evaluation",
        path: ["confidence_level"],
      });
    }

    const hasInput =
      val.student_text.trim().length > 0 ||
      val.scratchpad_latex.trim().length > 0 ||
      Boolean(val.audio_base64 && val.audio_base64.trim().length > 0);
    if (!hasInput) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: "Provide student_text, audio_base64, or scratchpad_latex",
      });
    }
  });

export type EvaluateRequest = z.infer<typeof EvaluateRequestSchema>;

export const PropositionResultSchema = z.object({
  id: z.string().min(1),
  status: z.enum(["covered", "partial", "missing"]),
  note: z.string().default(""),
});

export const SocraticVerdictSchema = z.object({
  status: z.enum(["socratic_followup", "completed"]),
  proposition_results: z.array(PropositionResultSchema).default([]),
  detected_errors: z.array(z.string()).default([]),
  feedback: z.string().default(""),
  socratic_question: z.string().nullable().default(null),
  suggested_rating: z
    .number()
    .transform((n) => Math.min(4, Math.max(1, Math.round(n))) as 1 | 2 | 3 | 4),
});

export type SocraticVerdict = z.infer<typeof SocraticVerdictSchema>;

export const PencilRequestSchema = z.object({
  image_base64: z.string().min(1),
  mime_type: z.string().default("image/png"),
  context_hint: z.string().optional(),
  card_id: z.string().uuid().optional(),
  notebook_id: z.string().uuid().optional(),
  kind: z.enum(["review_scratchpad", "live_notebook_page"]).default("review_scratchpad"),
  pk_drawing_b64: z.string().optional(),
  strokes_json: z.unknown().optional(),
});

export type PencilRequest = z.infer<typeof PencilRequestSchema>;

export const PencilLatexResultSchema = z.object({
  latex: z.string().default(""),
  confidence: z
    .number()
    .min(0)
    .max(1)
    .optional()
    .default(0.9),
});

export type PencilLatexResult = z.infer<typeof PencilLatexResultSchema>;
