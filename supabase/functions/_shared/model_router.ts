import { parseLlmJson } from "./json_repair.ts";
import {
  PencilLatexResultSchema,
  type PencilLatexResult,
  SocraticVerdictSchema,
  type SocraticVerdict,
} from "./schemas.ts";

export interface EdgeRouterConfig {
  geminiKey: string;
  groqKey: string;
  nvidiaKey: string;
  visionRealtimePrimary: string;
  visionRealtimeFallback: string;
  socraticPrimary: string;
  socraticFallback: string;
  sttPrimary: string;
}

export function loadEdgeRouterConfig(): EdgeRouterConfig {
  return {
    geminiKey: (Deno.env.get("GEMINI_API_KEY") ?? "").trim(),
    groqKey: (Deno.env.get("GROQ_API_KEY") ?? "").trim(),
    nvidiaKey: (Deno.env.get("NVIDIA_API_KEY") ?? "").trim(),
    visionRealtimePrimary:
      (Deno.env.get("KANDLY_VISION_REALTIME_MODEL") ?? "gemini-2.5-flash").trim(),
    visionRealtimeFallback:
      (Deno.env.get("KANDLY_VISION_REALTIME_FALLBACK_MODEL") ??
        "qwen/qwen2.5-vl-72b-instruct").trim(),
    socraticPrimary:
      (Deno.env.get("KANDLY_SOCRATIC_MODEL") ?? "gemini-2.5-flash").trim(),
    socraticFallback:
      (Deno.env.get("KANDLY_SOCRATIC_FALLBACK_MODEL") ??
        "meta/llama-3.3-70b-instruct").trim(),
    sttPrimary:
      (Deno.env.get("KANDLY_STT_MODEL") ?? "whisper-large-v3-turbo").trim(),
  };
}

export function audioExtensionFromMime(mimeType: string): string {
  const lower = mimeType.toLowerCase();
  if (lower.includes("webm")) return "webm";
  if (lower.includes("mp4") || lower.includes("m4a") || lower.includes("aac")) return "m4a";
  if (lower.includes("ogg") || lower.includes("opus")) return "ogg";
  if (lower.includes("mpeg") || lower.includes("mp3")) return "mp3";
  if (lower.includes("flac")) return "flac";
  if (lower.includes("wav")) return "wav";
  return "webm";
}

function decodeBase64ToBytes(b64: string): Uint8Array {
  const bin = atob(b64);
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) {
    bytes[i] = bin.charCodeAt(i);
  }
  return bytes;
}

export async function transcribeAudioWithFallback(
  audioBase64: string,
  mimeType: string,
  glossaryTerms: string[],
  cfg: EdgeRouterConfig,
): Promise<string> {
  const glossaryHint = glossaryTerms.join(", ");

  if (cfg.groqKey) {
    const ext = audioExtensionFromMime(mimeType);
    const form = new FormData();
    const bytes = decodeBase64ToBytes(audioBase64);
    const copy = new Uint8Array(bytes.byteLength);
    copy.set(bytes);
    form.append("file", new Blob([copy.buffer], { type: mimeType }), `answer.${ext}`);
    form.append("model", cfg.sttPrimary);
    if (glossaryHint) {
      form.append("prompt", `Technical terms: ${glossaryHint}`);
    }
    const resp = await fetch("https://api.groq.com/openai/v1/audio/transcriptions", {
      method: "POST",
      headers: { Authorization: `Bearer ${cfg.groqKey}` },
      body: form,
    });
    if (resp.ok) {
      const data = await resp.json();
      if (data?.text) return String(data.text).trim();
    }
  }

  if (!cfg.geminiKey) {
    throw new Error("Neither GROQ_API_KEY nor GEMINI_API_KEY is available for audio transcription.");
  }

  const gResp = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(cfg.visionRealtimePrimary)}:generateContent?key=${encodeURIComponent(cfg.geminiKey)}`,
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

export async function runSocraticJudgeWithFallback(
  systemPrompt: string,
  payload: Record<string, unknown>,
  cfg: EdgeRouterConfig,
): Promise<SocraticVerdict> {
  const errors: string[] = [];

  if (cfg.geminiKey) {
    try {
      const resp = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(cfg.socraticPrimary)}:generateContent?key=${encodeURIComponent(cfg.geminiKey)}`,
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
        const raw = String(data?.candidates?.[0]?.content?.parts?.[0]?.text ?? "{}");
        return SocraticVerdictSchema.parse(parseLlmJson(raw));
      }
      errors.push(`Gemini(${resp.status}): ${await resp.text()}`);
    } catch (err) {
      errors.push(`Gemini: ${String(err)}`);
    }
  }

  if (cfg.nvidiaKey) {
    try {
      const resp = await fetch("https://integrate.api.nvidia.com/v1/chat/completions", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${cfg.nvidiaKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          model: cfg.socraticFallback,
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
        const raw = String(data?.choices?.[0]?.message?.content ?? "{}");
        return SocraticVerdictSchema.parse(parseLlmJson(raw));
      }
      errors.push(`NVIDIA(${resp.status}): ${await resp.text()}`);
    } catch (err) {
      errors.push(`NVIDIA: ${String(err)}`);
    }
  }

  throw new Error(`No LLM provider succeeded for socratic evaluation: ${errors.join(" | ")}`);
}

export async function runPencilToLatexWithFallback(
  prompt: string,
  imageBase64: string,
  mimeType: string,
  cfg: EdgeRouterConfig,
): Promise<PencilLatexResult> {
  const errors: string[] = [];

  if (cfg.geminiKey) {
    try {
      const resp = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(cfg.visionRealtimePrimary)}:generateContent?key=${encodeURIComponent(cfg.geminiKey)}`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            contents: [
              {
                parts: [
                  { text: prompt },
                  { inline_data: { mime_type: mimeType, data: imageBase64 } },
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
      if (resp.ok) {
        const data = await resp.json();
        const rawText = String(data?.candidates?.[0]?.content?.parts?.[0]?.text ?? "{}");
        return PencilLatexResultSchema.parse(parseLlmJson(rawText));
      }
      errors.push(`Gemini(${resp.status}): ${await resp.text()}`);
    } catch (err) {
      errors.push(`Gemini: ${String(err)}`);
    }
  }

  if (cfg.nvidiaKey) {
    try {
      const resp = await fetch("https://integrate.api.nvidia.com/v1/chat/completions", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${cfg.nvidiaKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          model: cfg.visionRealtimeFallback,
          temperature: 0.0,
          max_tokens: 1024,
          messages: [
            {
              role: "user",
              content: [
                { type: "text", text: prompt },
                {
                  type: "image_url",
                  image_url: { url: `data:${mimeType};base64,${imageBase64}` },
                },
              ],
            },
          ],
        }),
      });
      if (resp.ok) {
        const data = await resp.json();
        const rawText = String(data?.choices?.[0]?.message?.content ?? "{}");
        return PencilLatexResultSchema.parse(parseLlmJson(rawText));
      }
      errors.push(`NVIDIA(${resp.status}): ${await resp.text()}`);
    } catch (err) {
      errors.push(`NVIDIA: ${String(err)}`);
    }
  }

  throw new Error(`No vision provider succeeded for pencil-to-latex: ${errors.join(" | ")}`);
}

export async function runVisionJsonWithFallback(
  prompt: string,
  imageBase64: string,
  mimeType: string,
  cfg: EdgeRouterConfig,
): Promise<unknown> {
  const errors: string[] = [];

  if (cfg.geminiKey) {
    try {
      const resp = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(cfg.visionRealtimePrimary)}:generateContent?key=${encodeURIComponent(cfg.geminiKey)}`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            contents: [
              {
                parts: [
                  { text: prompt },
                  { inline_data: { mime_type: mimeType, data: imageBase64 } },
                ],
              },
            ],
            generationConfig: {
              temperature: 0.1,
              responseMimeType: "application/json",
            },
          }),
        },
      );
      if (resp.ok) {
        const data = await resp.json();
        const rawText = String(data?.candidates?.[0]?.content?.parts?.[0]?.text ?? "{}");
        return parseLlmJson(rawText);
      }
      errors.push(`Gemini(${resp.status}): ${await resp.text()}`);
    } catch (err) {
      errors.push(`Gemini: ${String(err)}`);
    }
  }

  if (cfg.nvidiaKey) {
    try {
      const resp = await fetch("https://integrate.api.nvidia.com/v1/chat/completions", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${cfg.nvidiaKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          model: cfg.visionRealtimeFallback,
          temperature: 0.1,
          max_tokens: 2048,
          messages: [
            {
              role: "user",
              content: [
                { type: "text", text: prompt },
                {
                  type: "image_url",
                  image_url: { url: `data:${mimeType};base64,${imageBase64}` },
                },
              ],
            },
          ],
        }),
      });
      if (resp.ok) {
        const data = await resp.json();
        const rawText = String(data?.choices?.[0]?.message?.content ?? "{}");
        return parseLlmJson(rawText);
      }
      errors.push(`NVIDIA(${resp.status}): ${await resp.text()}`);
    } catch (err) {
      errors.push(`NVIDIA: ${String(err)}`);
    }
  }

  throw new Error(`No vision provider succeeded for lasso-action: ${errors.join(" | ")}`);
}
