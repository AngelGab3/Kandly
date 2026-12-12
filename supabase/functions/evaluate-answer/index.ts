import { createClient } from "jsr:@supabase/supabase-js@2";
import { buildCorsHeaders, jsonResponse } from "../_shared/cors.ts";
import { type FsrsCardState, type FsrsRating, scheduleFsrsReview } from "../_shared/fsrs.ts";
import {
  loadEdgeRouterConfig,
  runSocraticJudgeWithFallback,
  transcribeAudioWithFallback,
} from "../_shared/model_router.ts";
import { EvaluateRequestSchema } from "../_shared/schemas.ts";

const SOCRATIC_SYSTEM_PROMPT =
  `You are a rigorous yet encouraging bilingual (Spanish/English) socratic evaluator for Physics, Mathematics, and Computer Science.
RULES:
1. BILINGUAL FLEXIBILITY: Accept answers in Spanish, English, or mixed Spanish/English code-switching with ZERO language penalty, regardless of the card's language.
2. EVALUATE BY PROPOSITION: Score each proposition in atomic_rubric individually as "covered", "partial", or "missing", and detect any mathematical/physical falsehood.
3. MAX 1 SOCRATIC FOLLOWUP:
   - If attempt_count == 1 AND at least one required:true proposition is missing/partial OR there is a subtle misconception, set status to "socratic_followup" and ask ONE sharp boundary question (in the student's response language) without giving away the answer.
   - If all required propositions are covered cleanly without falsehoods, OR if attempt_count == 2, set status to "completed".
4. RATING SUGGESTION: 1=Again, 2=Hard, 3=Good, 4=Easy.

Return ONLY valid JSON:
{
  "status": "socratic_followup" | "completed",
  "proposition_results": [{"id": "p1", "status": "covered" | "partial" | "missing", "note": "..."}],
  "detected_errors": ["..."],
  "feedback": "...",
  "socratic_question": "... or null",
  "suggested_rating": 1 | 2 | 3 | 4
}`;

function mapDbFsrsRow(fsrsRow: Record<string, unknown> | null): FsrsCardState | null {
  if (!fsrsRow) return null;
  const rawJson = (fsrsRow.state_json ?? {}) as Record<string, unknown>;
  const cardId = typeof rawJson.card_id === "number" ? rawJson.card_id : 0;
  return {
    card_id: cardId,
    state: Number(fsrsRow.state ?? 1),
    step: fsrsRow.step === null || fsrsRow.step === undefined ? null : Number(fsrsRow.step),
    stability: fsrsRow.stability !== null && fsrsRow.stability !== undefined
      ? Number(fsrsRow.stability)
      : null,
    difficulty: fsrsRow.difficulty !== null && fsrsRow.difficulty !== undefined
      ? Number(fsrsRow.difficulty)
      : null,
    due: String(fsrsRow.due),
    last_review: fsrsRow.last_review ? String(fsrsRow.last_review) : null,
    reps: Number(fsrsRow.reps ?? 0),
    lapses: Number(fsrsRow.lapses ?? 0),
  };
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: buildCorsHeaders(req) });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonResponse({ error: "Missing Authorization header" }, 401, req);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseAnon = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
    const cfg = loadEdgeRouterConfig();

    const supabase = createClient(supabaseUrl, supabaseAnon, {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: authData, error: authErr } = await supabase.auth.getUser();
    if (authErr || !authData.user) {
      return jsonResponse({ error: "Unauthorized" }, 401, req);
    }
    const userId = authData.user.id;

    let rawJsonBody: unknown;
    try {
      rawJsonBody = await req.json();
    } catch {
      return jsonResponse({ error: "Invalid JSON payload" }, 400, req);
    }

    const parsedReq = EvaluateRequestSchema.safeParse(rawJsonBody);
    if (!parsedReq.success) {
      return jsonResponse(
        { error: "Validation error", details: parsedReq.error.flatten() },
        400,
        req,
      );
    }
    const body = parsedReq.data;

    if (body.action === "override_rating") {
      const targetRating = body.override_rating as FsrsRating;
      let logQuery = supabase
        .from("review_logs")
        .select("*")
        .eq("user_id", userId)
        .eq("card_id", body.card_id);
      if (body.review_log_id) {
        logQuery = logQuery.eq("id", body.review_log_id);
      } else {
        logQuery = logQuery.order("reviewed_at", { ascending: false }).limit(1);
      }

      const { data: existingLog, error: logFetchErr } = await logQuery.maybeSingle();
      if (logFetchErr) {
        return jsonResponse({ error: `Failed to fetch review_log: ${logFetchErr.message}` }, 500, req);
      }
      if (!existingLog) {
        return jsonResponse({ error: "Review log not found for rating override" }, 404, req);
      }
      const preReviewFsrs = existingLog.pre_review_fsrs_json as Partial<FsrsCardState> | null;
      if (!preReviewFsrs) {
        return jsonResponse(
          { error: "Review log does not contain pre_review_fsrs_json snapshot" },
          409,
          req,
        );
      }

      const recomputed = scheduleFsrsReview(
        preReviewFsrs,
        targetRating,
        String(existingLog.reviewed_at),
      );
      const hypercorrection = Number(existingLog.confidence_level) === 3 && targetRating <= 2;

      const { error: upsertErr } = await supabase.from("fsrs_states").upsert({
        card_id: body.card_id,
        user_id: userId,
        state_json: recomputed.state_json,
        stability: recomputed.stability,
        difficulty: recomputed.difficulty,
        step: recomputed.step,
        elapsed_days: recomputed.elapsed_days,
        scheduled_days: recomputed.scheduled_days,
        reps: recomputed.reps,
        lapses: recomputed.lapses,
        state: recomputed.state,
        due: recomputed.due,
        last_review: recomputed.last_review,
      });
      if (upsertErr) {
        return jsonResponse({ error: `Failed updating fsrs_states: ${upsertErr.message}` }, 500, req);
      }

      const { error: updateLogErr } = await supabase
        .from("review_logs")
        .update({
          rating: targetRating,
          hypercorrection_triggered: hypercorrection,
        })
        .eq("id", existingLog.id)
        .eq("user_id", userId);
      if (updateLogErr) {
        return jsonResponse({ error: `Failed updating review_logs: ${updateLogErr.message}` }, 500, req);
      }

      return jsonResponse({
        status: "overridden",
        card_id: body.card_id,
        review_log_id: existingLog.id,
        rating: targetRating,
        hypercorrection_triggered: hypercorrection,
        due: recomputed.due,
        stability: recomputed.stability,
        difficulty: recomputed.difficulty,
        reps: recomputed.reps,
        lapses: recomputed.lapses,
        state: recomputed.state,
        step: recomputed.step,
      }, 200, req);
    }

    const { data: card, error: cardErr } = await supabase
      .from("cards")
      .select("*")
      .eq("id", body.card_id)
      .single();
    if (cardErr || !card) {
      return jsonResponse({ error: "Card not found" }, 404, req);
    }

    const { data: fsrsRow, error: fsrsFetchErr } = await supabase
      .from("fsrs_states")
      .select("*")
      .eq("card_id", body.card_id)
      .maybeSingle();
    if (fsrsFetchErr) {
      return jsonResponse({ error: `Failed reading fsrs_states: ${fsrsFetchErr.message}` }, 500, req);
    }

    let transcript = body.student_text.trim();
    if (body.audio_base64) {
      const spoken = await transcribeAudioWithFallback(
        body.audio_base64,
        body.audio_mime_type,
        (card.glossary_terms as string[]) ?? [],
        cfg,
      );
      transcript = transcript ? `${transcript}\n${spoken}` : spoken;
    }

    const scratchpadLatex = body.scratchpad_latex.trim();
    if (!transcript && !scratchpadLatex) {
      return jsonResponse({ error: "Provide text, audio_base64, or scratchpad_latex" }, 400, req);
    }

    const verdict = await runSocraticJudgeWithFallback(
      SOCRATIC_SYSTEM_PROMPT,
      {
        card_title: card.title,
        card_language: card.language,
        prompt_latex: card.prompt_latex,
        formal_synthesis_latex: card.formal_synthesis_latex,
        atomic_rubric: card.atomic_rubric,
        attempt_count: body.attempt_count,
        confidence_level: body.confidence_level,
        prior_socratic_question: body.prior_socratic_question ?? null,
        student_text_or_transcript: transcript,
        student_scratchpad_latex: scratchpadLatex,
      },
      cfg,
    );

    const status = body.attempt_count === 2 ? "completed" : verdict.status;
    const suggestedRating = verdict.suggested_rating as FsrsRating;
    const finalRating = body.override_rating ?? suggestedRating;

    if (status !== "completed") {
      return jsonResponse({
        ...verdict,
        status,
        suggested_rating: suggestedRating,
        transcript_text: transcript,
        hypercorrection_triggered: false,
      }, 200, req);
    }

    const confidenceLevel = body.confidence_level ?? 2;
    const hypercorrectionTriggered = confidenceLevel === 3 && finalRating <= 2;
    const preReviewFsrs: FsrsCardState = mapDbFsrsRow(fsrsRow as Record<string, unknown> | null) ?? {
      card_id: 0,
      state: 1,
      step: 0,
      stability: null,
      difficulty: null,
      due: new Date().toISOString(),
      last_review: null,
      reps: 0,
      lapses: 0,
    };

    const nextFsrs = scheduleFsrsReview(preReviewFsrs, finalRating);

    const { error: upsertErr } = await supabase.from("fsrs_states").upsert({
      card_id: card.id,
      user_id: userId,
      state_json: nextFsrs.state_json,
      stability: nextFsrs.stability,
      difficulty: nextFsrs.difficulty,
      step: nextFsrs.step,
      elapsed_days: nextFsrs.elapsed_days,
      scheduled_days: nextFsrs.scheduled_days,
      reps: nextFsrs.reps,
      lapses: nextFsrs.lapses,
      state: nextFsrs.state,
      due: nextFsrs.due,
      last_review: nextFsrs.last_review,
    });
    if (upsertErr) {
      return jsonResponse({ error: `Failed saving fsrs_states: ${upsertErr.message}` }, 500, req);
    }

    const { data: insertedLog, error: logErr } = await supabase
      .from("review_logs")
      .insert({
        user_id: userId,
        card_id: card.id,
        confidence_level: confidenceLevel,
        rating: finalRating,
        attempt_count: body.attempt_count,
        transcript_text: transcript,
        scratchpad_latex: scratchpadLatex,
        rubric_evaluation: verdict,
        socratic_followup: body.prior_socratic_question ?? null,
        hypercorrection_triggered: hypercorrectionTriggered,
        hypercorrection_resolved: false,
        pre_review_fsrs_json: preReviewFsrs,
        reviewed_at: nextFsrs.last_review,
      })
      .select("id")
      .single();
    if (logErr) {
      return jsonResponse({ error: `Failed saving review_logs: ${logErr.message}` }, 500, req);
    }

    return jsonResponse({
      ...verdict,
      status: "completed",
      review_log_id: insertedLog?.id ?? null,
      suggested_rating: suggestedRating,
      final_rating: finalRating,
      transcript_text: transcript,
      hypercorrection_triggered: hypercorrectionTriggered,
      formal_synthesis_latex: card.formal_synthesis_latex,
      back_svg_path: card.back_svg_path,
      next_due: nextFsrs.due,
      stability: nextFsrs.stability,
      difficulty: nextFsrs.difficulty,
      reps: nextFsrs.reps,
      lapses: nextFsrs.lapses,
      pre_review_fsrs_json: preReviewFsrs,
    }, 200, req);
  } catch (err) {
    return jsonResponse({ error: String(err) }, 500, req);
  }
});
