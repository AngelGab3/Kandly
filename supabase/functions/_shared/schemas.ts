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

export const AnchorBBoxSchema = z.object({
  x: z.number().min(0),
  y: z.number().min(0),
  width: z.number().positive(),
  height: z.number().positive(),
});

export const LassoActionRequestSchema = z.object({
  action: z.enum(["audit_proof", "distill_cards"]),
  notebook_id: z.string().uuid(),
  page_id: z.string().uuid(),
  page_index: z.number().int().min(0).default(0),
  anchor_bbox: AnchorBBoxSchema,
  image_base64: z.string().min(1),
  mime_type: z.string().default("image/png"),
  latex_hint: z.string().optional().default(""),
  subject_area: z
    .enum(["physics", "mathematics", "computer_science", "interdisciplinary"])
    .default("interdisciplinary"),
  language: z.enum(["es", "en"]).default("es"),
});

export type LassoActionRequest = z.infer<typeof LassoActionRequestSchema>;

export const LassoAuditResultSchema = z.object({
  verdict: z.enum(["sound", "needs_hypothesis", "sign_or_algebra_error", "boundary_missing"]).default("needs_hypothesis"),
  marginal_note: z.string().default(""),
  socratic_question: z.string().default(""),
  missing_hypotheses: z.array(z.string()).default([]),
});

export type LassoAuditResult = z.infer<typeof LassoAuditResultSchema>;

export const DistilledCardItemSchema = z.object({
  title: z.string().min(1),
  archetype: z
    .enum(["oral_synthesis", "hypothesis_breaker", "visual_prediction", "semantic_bridge"])
    .default("oral_synthesis"),
  prompt_latex: z.string().min(1),
  formal_synthesis_latex: z.string().min(1),
  glossary_terms: z.array(z.string()).default([]),
  atomic_rubric: z.object({
    propositions: z.array(
      z.object({
        id: z.string().min(1),
        statement: z.string().min(1),
        required: z.boolean().default(true),
        weight: z.number().min(0).max(1).default(0.34),
      }),
    ).default([]),
    common_misconception: z.string().default(""),
  }),
});

export const LassoDistillResultSchema = z.object({
  concept_title: z.string().min(1),
  summary_latex: z.string().default(""),
  importance_score: z.number().min(0).max(1).default(0.75),
  cards: z.array(DistilledCardItemSchema).min(1),
});

export type LassoDistillResult = z.infer<typeof LassoDistillResultSchema>;
