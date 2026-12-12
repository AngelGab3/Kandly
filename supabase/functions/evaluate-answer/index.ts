import { createClient } from "jsr:@supabase/supabase-js@2";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";
import { type FsrsRating, scheduleFsrsReview } from "../_shared/fsrs.ts";

interface EvaluateRequest {
  card_id: string;
  confidence_level: 1 | 2 | 3;
  attempt_count?: 1 | 2;
  student_text?: string;
  scratchpad_latex?: string;
  audio_base64?: string;
  audio_mime_type?: string;
  prior_socratic_question?: string | null;
  override_rating?: FsrsRating;
}

function decodeBase64ToBytes(b64: string): Uint8Array {
  const bin = atob(b64);
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) {
    bytes[i] = bin.charCodeAt(i);
  }
  return bytes;
}

async function transcribeAudio(
  audioBase64: string,
  mimeType: string,
  glossaryTerms: string[],
  groqKey: string,
  geminiKey: string,
): Promise<string> {
  const glossaryHint = glossaryTerms.join(", ");

  if (groqKey) {
    const ext = mimeType.includes("mp4") || mimeType.includes("m4a")
      ? "m4a"
      : mimeType.includes("ogg")
      ? "ogg"
      : "wav";
    const form = new FormData();
    const bytes = decodeBase64ToBytes(audioBase64);
    form.append("file", new Blob([bytes], { type: mimeType }), `answer.${ext}`);
    form.append("model", "whisper-large-v3-turbo");
    if (glossaryHint) {
      form.append("prompt", `Technical terms: ${glossaryHint}`);
    }
    const resp = await fetch("https://api.groq.com/openai/v1/audio/transcriptions", {
      method: "POST",
      headers: { Authorization: `Bearer ${groqKey}` },
      body: form,
    });
    if (resp.ok) {
      const data = await resp.json();
      if (data?.text) return String(data.text).trim();
    }
  }

  if (!geminiKey) {
    throw new Error("Neither GROQ_API_KEY nor GEMINI_API_KEY is available for audio transcription.");
  }

  const gResp = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${encodeURIComponent(geminiKey)}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [
          {
            parts: [
              {
                text:
                  "Transcribe this student's spoken physics/math/CS answer verbatim. " +
                  "Preserve Spanish/English code-switching and mathematical terms. " +
                  `Glossary hints: ${glossaryHint}`,
              },
              { inline_data: { mime_type: mimeType, data: audioBase64 } },
            ],
          },
        ],
        generationConfig: { temperature: 0.0 },
      }),
    },
  );
  if (!gResp.ok) {
    throw new Error(`Gemini STT failed: ${await gResp.text()}`);
  }
  const gJson = await gResp.json();
  return String(gJson?.candidates?.[0]?.content?.parts?.[0]?.text ?? "").trim();
}

async function callSocraticJudge(
  payload: Record<string, unknown>,
  geminiKey: string,
  nvidiaKey: string,
): Promise<Record<string, unknown>> {
  const systemPrompt = `You are a rigorous yet encouraging bilingual (Spanish/English) socratic evaluator for Physics, Mathematics, and Computer Science.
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

  if (geminiKey) {
    const resp = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${encodeURIComponent(geminiKey)}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          system_instruction: { parts: [{ text: systemPrompt }] },
          contents: [{ role: "user", parts: [{ text: JSON.stringify(payload) }] }],
          generationConfig: {
            temperature: 0.1,
            responseMimeType: "application/json",
          },
        }),
      },
    );
    if (resp.ok) {
      const data = await resp.json();
      const raw = data?.candidates?.[0]?.content?.parts?.[0]?.text ?? "{}";
      return JSON.parse(raw);
    }
  }

  if (nvidiaKey) {
    const resp = await fetch("https://integrate.api.nvidia.com/v1/chat/completions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${nvidiaKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "meta/llama-3.3-70b-instruct",
        temperature: 0.1,
        response_format: { type: "json_object" },
        messages: [
          { role: "system", content: systemPrompt },
          { role: "user", content: JSON.stringify(payload) },
        ],
      }),
    });
    if (resp.ok) {
      const data = await resp.json();
      const raw = data?.choices?.[0]?.message?.content ?? "{}";
      return JSON.parse(raw);
    }
  }

  throw new Error("No LLM provider succeeded for socratic evaluation.");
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
    const groqKey = Deno.env.get("GROQ_API_KEY") ?? "";
    const nvidiaKey = Deno.env.get("NVIDIA_API_KEY") ?? "";

    const supabase = createClient(supabaseUrl, supabaseAnon, {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: authData, error: authErr } = await supabase.auth.getUser();
    if (authErr || !authData.user) {
      return jsonResponse({ error: "Unauthorized" }, 401);
    }
    const userId = authData.user.id;

    const body = (await req.json()) as EvaluateRequest;
    if (!body.card_id || ![1, 2, 3].includes(body.confidence_level)) {
      return jsonResponse({ error: "card_id and confidence_level (1..3) are required" }, 400);
    }
    const attemptCount = body.attempt_count === 2 ? 2 : 1;

    const { data: card, error: cardErr } = await supabase
      .from("cards")
      .select("*")
      .eq("id", body.card_id)
      .single();
    if (cardErr || !card) {
      return jsonResponse({ error: "Card not found" }, 404);
    }

    const { data: fsrsRow } = await supabase
      .from("fsrs_states")
      .select("*")
      .eq("card_id", body.card_id)
      .maybeSingle();

    let transcript = (body.student_text ?? "").trim();
    if (body.audio_base64) {
      const spoken = await transcribeAudio(
        body.audio_base64,
        body.audio_mime_type ?? "audio/wav",
        (card.glossary_terms as string[]) ?? [],
        groqKey,
        geminiKey,
      );
      transcript = transcript ? `${transcript}\n${spoken}` : spoken;
    }

    const scratchpadLatex = (body.scratchpad_latex ?? "").trim();
    if (!transcript && !scratchpadLatex) {
      return jsonResponse({ error: "Provide text, audio_base64, or scratchpad_latex" }, 400);
    }

    const verdict = await callSocraticJudge(
      {
        card_title: card.title,
        card_language: card.language,
        prompt_latex: card.prompt_latex,
        formal_synthesis_latex: card.formal_synthesis_latex,
        atomic_rubric: card.atomic_rubric,
        attempt_count: attemptCount,
        confidence_level: body.confidence_level,
        prior_socratic_question: body.prior_socratic_question ?? null,
        student_text_or_transcript: transcript,
        student_scratchpad_latex: scratchpadLatex,
      },
      geminiKey,
      nvidiaKey,
    );

    const status = attemptCount === 2 ? "completed" : String(verdict.status ?? "completed");
    const suggestedRating = Math.min(4, Math.max(1, Number(verdict.suggested_rating ?? 3))) as FsrsRating;
    const finalRating = body.override_rating ?? suggestedRating;

    if (status !== "completed") {
      return jsonResponse({
        ...verdict,
        status,
        suggested_rating: suggestedRating,
        transcript_text: transcript,
        hypercorrection_triggered: false,
      });
    }

    const hypercorrectionTriggered = body.confidence_level === 3 && finalRating <= 2;
    const currentFsrs = fsrsRow
      ? {
          state: Number(fsrsRow.state ?? 1),
          step: Number(fsrsRow.step ?? 0),
          stability: fsrsRow.stability !== null ? Number(fsrsRow.stability) : null,
          difficulty: fsrsRow.difficulty !== null ? Number(fsrsRow.difficulty) : null,
          due: String(fsrsRow.due),
          last_review: fsrsRow.last_review ? String(fsrsRow.last_review) : null,
          reps: Number(fsrsRow.reps ?? 0),
          lapses: Number(fsrsRow.lapses ?? 0),
        }
      : null;

    const nextFsrs = scheduleFsrsReview(currentFsrs, finalRating);

    await supabase.from("fsrs_states").upsert({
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

    await supabase.from("review_logs").insert({
      user_id: userId,
      card_id: card.id,
      confidence_level: body.confidence_level,
      rating: finalRating,
      attempt_count: attemptCount,
      transcript_text: transcript,
      scratchpad_latex: scratchpadLatex,
      rubric_evaluation: verdict,
      socratic_followup: body.prior_socratic_question ?? null,
      hypercorrection_triggered: hypercorrectionTriggered,
      hypercorrection_resolved: false,
    });

    return jsonResponse({
      ...verdict,
      status: "completed",
      suggested_rating: suggestedRating,
      final_rating: finalRating,
      transcript_text: transcript,
      hypercorrection_triggered: hypercorrectionTriggered,
      formal_synthesis_latex: card.formal_synthesis_latex,
      back_svg_path: card.back_svg_path,
      next_due: nextFsrs.due,
    });
  } catch (err) {
    return jsonResponse({ error: String(err) }, 500);
  }
});
