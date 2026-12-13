import { createClient } from "jsr:@supabase/supabase-js@2";
import { buildCorsHeaders, jsonResponse } from "../_shared/cors.ts";
import { FsrsStateCode } from "../_shared/fsrs.ts";
import {
  loadEdgeRouterConfig,
  runVisionJsonWithFallback,
} from "../_shared/model_router.ts";
import {
  LassoActionRequestSchema,
  LassoAuditResultSchema,
  LassoDistillResultSchema,
} from "../_shared/schemas.ts";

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
    if (!cfg.geminiKey && !cfg.nvidiaKey) {
      return jsonResponse(
        { error: "Neither GEMINI_API_KEY nor NVIDIA_API_KEY is configured" },
        500,
        req,
      );
    }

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

    const parsedReq = LassoActionRequestSchema.safeParse(rawJsonBody);
    if (!parsedReq.success) {
      return jsonResponse(
        { error: "Validation error", details: parsedReq.error.flatten() },
        400,
        req,
      );
    }
    const body = parsedReq.data;

    if (body.action === "audit_proof") {
      const prompt =
        `You are a rigorous Socratic tutor in physics, mathematics, and computer science. ` +
        `Inspect the handwritten derivation crop in ${body.language === "es" ? "Spanish" : "English"}. ` +
        `Look for missing hypotheses, sign errors, omitted boundary/domain conditions, or quantifier jumps. ` +
        (body.latex_hint ? `Recognized LaTeX context: ${body.latex_hint}. ` : "") +
        `Respond ONLY with strict JSON: {"verdict": "sound|needs_hypothesis|sign_or_algebra_error|boundary_missing", ` +
        `"marginal_note": "concise non-intrusive margin annotation", ` +
        `"socratic_question": "one sharp guiding question", "missing_hypotheses": ["..."]}`;

      const raw = await runVisionJsonWithFallback(prompt, body.image_base64, body.mime_type, cfg);
      const audit = LassoAuditResultSchema.parse(raw);
      return jsonResponse({ action: "audit_proof", ...audit }, 200, req);
    }

    // action === "distill_cards"
    const prompt =
      `You are Kandly's pedagogical architect for ${body.subject_area}. ` +
      `Analyze the handwritten lasso selection and distill 1 high-value structural concept and 1-2 active cards ` +
      `(archetypes: oral_synthesis, hypothesis_breaker, visual_prediction, semantic_bridge) in ` +
      `${body.language === "es" ? "academic Spanish" : "academic English"}. ` +
      `Use strict disciplinary titles (never meta-labels). ` +
      (body.latex_hint ? `LaTeX hint: ${body.latex_hint}. ` : "") +
      `Return ONLY strict JSON: {"concept_title":"...","summary_latex":"...","importance_score":0.85,` +
      `"cards":[{"title":"...","archetype":"oral_synthesis","prompt_latex":"...","formal_synthesis_latex":"...",` +
      `"glossary_terms":["..."],"atomic_rubric":{"propositions":[{"id":"p1","statement":"...","required":true,"weight":0.5}],"common_misconception":"..."}}]}`;

    const raw = await runVisionJsonWithFallback(prompt, body.image_base64, body.mime_type, cfg);
    const distilled = LassoDistillResultSchema.parse(raw);

    const { data: conceptRow, error: conceptErr } = await supabase
      .from("concepts")
      .insert({
        user_id: userId,
        notebook_id: body.notebook_id,
        page_id: body.page_id,
        title: distilled.concept_title,
        subject_area: body.subject_area,
        language: body.language,
        summary_latex: distilled.summary_latex,
        importance_score: distilled.importance_score,
        anchor_bbox_json: body.anchor_bbox,
      })
      .select("id")
      .single();

    if (conceptErr || !conceptRow) {
      return jsonResponse(
        { error: `Failed inserting concept: ${conceptErr?.message ?? "unknown"}` },
        500,
        req,
      );
    }

    const createdCardIds: string[] = [];
    const now = new Date();
    for (const c of distilled.cards) {
      const { data: cardRow, error: cardErr } = await supabase
        .from("cards")
        .insert({
          user_id: userId,
          concept_id: conceptRow.id,
          anchor_page_id: body.page_id,
          anchor_bbox_json: body.anchor_bbox,
          archetype: c.archetype,
          language: body.language,
          title: c.title,
          prompt_latex: c.prompt_latex,
          formal_synthesis_latex: c.formal_synthesis_latex,
          atomic_rubric: c.atomic_rubric,
          glossary_terms: c.glossary_terms,
          status: "active",
        })
        .select("id")
        .single();
      if (cardErr || !cardRow) {
        return jsonResponse(
          { error: `Failed inserting card: ${cardErr?.message ?? "unknown"}` },
          500,
          req,
        );
      }
      const dueIso = now.toISOString();
      const { error: fsrsErr } = await supabase.from("fsrs_states").insert({
        card_id: cardRow.id,
        user_id: userId,
        state_json: {
          state: FsrsStateCode.Learning,
          step: 0,
          stability: null,
          difficulty: null,
          due: dueIso,
          last_review: null,
        },
        stability: null,
        difficulty: null,
        step: 0,
        reps: 0,
        lapses: 0,
        state: FsrsStateCode.Learning,
        due: dueIso,
        last_review: null,
      });
      if (fsrsErr) {
        return jsonResponse({ error: `Failed inserting fsrs_state: ${fsrsErr.message}` }, 500, req);
      }
      createdCardIds.push(cardRow.id);
    }

    return jsonResponse(
      {
        action: "distill_cards",
        concept_id: conceptRow.id,
        concept_title: distilled.concept_title,
        card_ids: createdCardIds,
        anchor_bbox: body.anchor_bbox,
      },
      200,
      req,
    );
  } catch (err) {
    return jsonResponse({ error: String(err) }, 500, req);
  }
});
