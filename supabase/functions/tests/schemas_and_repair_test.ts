import { assertEquals } from "jsr:@std/assert@1";
import { parseLlmJson } from "../_shared/json_repair.ts";
import { audioExtensionFromMime } from "../_shared/model_router.ts";
import {
  EvaluateRequestSchema,
  PencilLatexResultSchema,
  PencilRequestSchema,
  SocraticVerdictSchema,
} from "../_shared/schemas.ts";

Deno.test("parseLlmJson repairs markdown fences and unescaped LaTeX backslashes", () => {
  const raw = '```json\n{"latex": "\\frac{\\theta}{2} + \\ket{\\psi} \\to \\nabla\\beta", "confidence": 0.94}\n```';
  const parsed = parseLlmJson(raw);
  const validated = PencilLatexResultSchema.parse(parsed);
  assertEquals(validated.latex, "\\frac{\\theta}{2} + \\ket{\\psi} \\to \\nabla\\beta");
  assertEquals(validated.confidence, 0.94);
});

Deno.test("parseLlmJson preserves legitimate JSON newlines and quotes", () => {
  const raw = '{"status": "completed", "feedback": "Line 1\\nLine 2 with \\"quote\\"", "suggested_rating": 3}';
  const parsed = parseLlmJson(raw);
  const verdict = SocraticVerdictSchema.parse(parsed);
  assertEquals(verdict.feedback, 'Line 1\nLine 2 with "quote"');
  assertEquals(verdict.suggested_rating, 3);
});

Deno.test("audioExtensionFromMime maps webm properly instead of falling back to wav", () => {
  assertEquals(audioExtensionFromMime("audio/webm"), "webm");
  assertEquals(audioExtensionFromMime("audio/webm;codecs=opus"), "webm");
  assertEquals(audioExtensionFromMime("audio/mp4"), "m4a");
  assertEquals(audioExtensionFromMime("audio/ogg"), "ogg");
  assertEquals(audioExtensionFromMime("audio/wav"), "wav");
});

Deno.test("EvaluateRequestSchema enforces input rules and override_rating mode", () => {
  const validEval = EvaluateRequestSchema.safeParse({
    card_id: "11111111-1111-4111-8111-111111111111",
    confidence_level: 3,
    student_text: "El estado mezcla tiene tr(rho^2) < 1",
  });
  assertEquals(validEval.success, true);

  const emptyInput = EvaluateRequestSchema.safeParse({
    card_id: "11111111-1111-4111-8111-111111111111",
    confidence_level: 2,
  });
  assertEquals(emptyInput.success, false);

  const validOverride = EvaluateRequestSchema.safeParse({
    action: "override_rating",
    card_id: "11111111-1111-4111-8111-111111111111",
    override_rating: 4,
  });
  assertEquals(validOverride.success, true);

  const invalidOverride = EvaluateRequestSchema.safeParse({
    action: "override_rating",
    card_id: "11111111-1111-4111-8111-111111111111",
  });
  assertEquals(invalidOverride.success, false);
});

Deno.test("PencilRequestSchema validates required base64", () => {
  assertEquals(
    PencilRequestSchema.safeParse({ image_base64: "abc123==" }).success,
    true,
  );
  assertEquals(
    PencilRequestSchema.safeParse({ image_base64: "" }).success,
    false,
  );
});
