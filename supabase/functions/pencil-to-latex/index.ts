import { createClient } from "jsr:@supabase/supabase-js@2";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";

interface PencilRequest {
  image_base64: string;
  mime_type?: string;
  context_hint?: string;
  card_id?: string;
  notebook_id?: string;
  kind?: "review_scratchpad" | "live_notebook_page";
  pk_drawing_b64?: string;
  strokes_json?: unknown;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonResponse({ error: "Missing Authorization header" }, 401);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseAnon = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
    const geminiKey = Deno.env.get("GEMINI_API_KEY") ?? "";
    if (!geminiKey) {
      return jsonResponse({ error: "GEMINI_API_KEY secret is not configured" }, 500);
    }

    const supabase = createClient(supabaseUrl, supabaseAnon, {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: authData, error: authErr } = await supabase.auth.getUser();
    if (authErr || !authData.user) {
      return jsonResponse({ error: "Unauthorized" }, 401);
    }
    const userId = authData.user.id;

    const body = (await req.json()) as PencilRequest;
    if (!body.image_base64) {
      return jsonResponse({ error: "image_base64 is required" }, 400);
    }

    const mimeType = body.mime_type || "image/png";
    const hintText = body.context_hint ? `Topic hint: ${body.context_hint}.` : "";
    const prompt =
      "Transcribe this handwritten mathematical, physics, or computer science expression into clean LaTeX. " +
      "Do NOT wrap the output in $ or $$ delimiters. Preserve Dirac notation (\\ket, \\bra), matrices, integrals, and subscripts faithfully. " +
      hintText +
      ' Return ONLY strict JSON: {"latex": "...", "confidence": 0.95}';

    const geminiResp = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${encodeURIComponent(geminiKey)}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [
            {
              parts: [
                { text: prompt },
                { inline_data: { mime_type: mimeType, data: body.image_base64 } },
              ],
            },
          ],
          generationConfig: {
            temperature: 0.0,
            responseMimeType: "application/json",
          },
        }),
      },
    );

    if (!geminiResp.ok) {
      const errTxt = await geminiResp.text();
      return jsonResponse({ error: `Gemini error: ${errTxt}` }, 502);
    }

    const geminiJson = await geminiResp.json();
    const rawText = geminiJson?.candidates?.[0]?.content?.parts?.[0]?.text ?? "{}";
    const parsed = JSON.parse(rawText) as { latex?: string; confidence?: number };
    const cleanLatex = (parsed.latex ?? "").trim().replace(/^\$+|\$+$/g, "");
    const confidence = Number(parsed.confidence ?? 0.9);

    let strokeDocumentId: string | null = null;
    if (body.pk_drawing_b64 || body.strokes_json) {
      const { data: docRow } = await supabase
        .from("stroke_documents")
        .insert({
          user_id: userId,
          kind: body.kind ?? "review_scratchpad",
          card_id: body.card_id ?? null,
          notebook_id: body.notebook_id ?? null,
          pk_drawing_b64: body.pk_drawing_b64 ?? null,
          strokes_json: body.strokes_json ?? null,
          recognized_latex: cleanLatex,
          updated_at: new Date().toISOString(),
        })
        .select("id")
        .single();
      strokeDocumentId = docRow?.id ?? null;
    }

    return jsonResponse({
      latex: cleanLatex,
      display_latex: cleanLatex ? `$$${cleanLatex}$$` : "",
      confidence,
      stroke_document_id: strokeDocumentId,
    });
  } catch (err) {
    return jsonResponse({ error: String(err) }, 500);
  }
});
