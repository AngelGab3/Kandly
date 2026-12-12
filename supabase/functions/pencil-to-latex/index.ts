import { createClient } from "jsr:@supabase/supabase-js@2";
import { buildCorsHeaders, jsonResponse } from "../_shared/cors.ts";
import {
  loadEdgeRouterConfig,
  runPencilToLatexWithFallback,
} from "../_shared/model_router.ts";
import { PencilRequestSchema } from "../_shared/schemas.ts";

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

    const parsedReq = PencilRequestSchema.safeParse(rawJsonBody);
    if (!parsedReq.success) {
      return jsonResponse(
        { error: "Validation error", details: parsedReq.error.flatten() },
        400,
        req,
      );
    }
    const body = parsedReq.data;

    const hintText = body.context_hint ? `Topic hint: ${body.context_hint}.` : "";
    const prompt =
      "Transcribe this handwritten mathematical, physics, or computer science expression into clean LaTeX. " +
      "Do NOT wrap the output in $ or $$ delimiters. Preserve Dirac notation (\\ket, \\bra), matrices, integrals, and subscripts faithfully. " +
      hintText +
      ' Return ONLY strict JSON: {"latex": "...", "confidence": 0.95}';

    const recognition = await runPencilToLatexWithFallback(
      prompt,
      body.image_base64,
      body.mime_type,
      cfg,
    );
    const cleanLatex = recognition.latex.trim().replace(/^\$+|\$+$/g, "");
    const confidence = recognition.confidence;

    let strokeDocumentId: string | null = null;
    if (body.pk_drawing_b64 || body.strokes_json) {
      const { data: docRow, error: insertErr } = await supabase
        .from("stroke_documents")
        .insert({
          user_id: userId,
          kind: body.kind,
          card_id: body.card_id ?? null,
          notebook_id: body.notebook_id ?? null,
          pk_drawing_b64: body.pk_drawing_b64 ?? null,
          strokes_json: body.strokes_json ?? null,
          recognized_latex: cleanLatex,
          updated_at: new Date().toISOString(),
        })
        .select("id")
        .single();
      if (insertErr) {
        return jsonResponse(
          { error: `Failed saving stroke_documents: ${insertErr.message}` },
          500,
          req,
        );
      }
      strokeDocumentId = docRow?.id ?? null;
    }

    return jsonResponse({
      latex: cleanLatex,
      display_latex: cleanLatex ? `$$${cleanLatex}$$` : "",
      confidence,
      stroke_document_id: strokeDocumentId,
    }, 200, req);
  } catch (err) {
    return jsonResponse({ error: String(err) }, 500, req);
  }
});
