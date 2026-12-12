// Resilient JSON extraction & LaTeX backslash repair for LLM responses.

const VALID_JSON_ESCAPES = new Set(['"', "\\", "/", "b", "f", "n", "r", "t", "u"]);

export function stripMarkdownFences(raw: string): string {
  const trimmed = raw.trim();
  const fenced = /^```(?:json)?\s*([\s\S]*?)\s*```$/i.exec(trimmed);
  if (fenced) {
    return fenced[1].trim();
  }
  return trimmed;
}

export function extractOutermostJsonObject(raw: string): string {
  const text = stripMarkdownFences(raw);
  const start = text.indexOf("{");
  const end = text.lastIndexOf("}");
  if (start >= 0 && end > start) {
    return text.slice(start, end + 1);
  }
  return text;
}

// Repairs unescaped single backslashes inside JSON string literals (e.g. \frac, \ket)
// while preserving valid JSON escapes (\", \\, \/, \b, \f, \n, \r, \t, \uXXXX).
// Exception: \begin, \theta, \tau, \times, \to, \beta, \rho, \nabla, \forall start with
// b/t/f/r/n — when followed by letters (e.g. \theta, \begin, \frac), treat as LaTeX backslash!
export function repairLatexJsonBackslashes(jsonText: string): string {
  let out = "";
  let inString = false;

  for (let i = 0; i < jsonText.length; i++) {
    const ch = jsonText[i];
    if (!inString) {
      if (ch === '"') {
        inString = true;
      }
      out += ch;
      continue;
    }

    if (ch === '"') {
      inString = false;
      out += ch;
      continue;
    }

    if (ch !== "\\") {
      out += ch;
      continue;
    }

    const next = i + 1 < jsonText.length ? jsonText[i + 1] : "";
    if (!next) {
      out += "\\\\";
      continue;
    }

    if (next === "\\" || next === '"' || next === "/") {
      out += "\\" + next;
      i += 1;
      continue;
    }

    if (next === "u") {
      const hex = jsonText.slice(i + 2, i + 6);
      if (/^[0-9a-fA-F]{4}$/.test(hex)) {
        out += "\\u" + hex;
        i += 5;
        continue;
      }
      out += "\\\\u";
      i += 1;
      continue;
    }

    if (VALID_JSON_ESCAPES.has(next)) {
      // Check for common LaTeX commands starting with b, f, n, r, t (e.g. \begin, \frac, \nabla, \rho, \theta)
      const afterNext = i + 2 < jsonText.length ? jsonText[i + 2] : "";
      if ((next === "b" || next === "f" || next === "n" || next === "r" || next === "t") && /[a-zA-Z]/.test(afterNext)) {
        out += "\\\\" + next;
        i += 1;
        continue;
      }
      out += "\\" + next;
      i += 1;
      continue;
    }

    // Any other character after '\' (e.g., \k, \s, \p, \l, \O, \{) is invalid JSON -> escape backslash
    out += "\\\\" + next;
    i += 1;
  }

  return out;
}

export function parseLlmJson(raw: string): Record<string, unknown> {
  const candidate = extractOutermostJsonObject(raw);
  try {
    const parsed = JSON.parse(candidate);
    if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
      return parsed as Record<string, unknown>;
    }
  } catch {
    // Fall through to LaTeX backslash repair
  }

  const repaired = repairLatexJsonBackslashes(candidate);
  const parsed = JSON.parse(repaired);
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
    throw new Error("LLM response JSON must be an object.");
  }
  return parsed as Record<string, unknown>;
}
