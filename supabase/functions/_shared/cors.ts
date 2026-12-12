const DEFAULT_ALLOWED_HEADERS = "authorization, x-client-info, apikey, content-type";
const DEFAULT_ALLOWED_METHODS = "POST, OPTIONS";

export function resolveCorsOrigin(requestOrigin?: string | null): string {
  const configured = (Deno.env.get("KANDLY_ALLOWED_ORIGINS") ?? "*").trim();
  if (!configured || configured === "*") {
    return "*";
  }
  const allowList = configured
    .split(",")
    .map((s) => s.trim())
    .filter((s) => s.length > 0);
  if (requestOrigin && allowList.includes(requestOrigin)) {
    return requestOrigin;
  }
  return allowList[0] ?? "*";
}

export function buildCorsHeaders(req?: Request): Record<string, string> {
  const origin = resolveCorsOrigin(req?.headers.get("Origin"));
  return {
    "Access-Control-Allow-Origin": origin,
    "Access-Control-Allow-Headers": DEFAULT_ALLOWED_HEADERS,
    "Access-Control-Allow-Methods": DEFAULT_ALLOWED_METHODS,
    "Vary": "Origin",
  };
}

export const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": DEFAULT_ALLOWED_HEADERS,
  "Access-Control-Allow-Methods": DEFAULT_ALLOWED_METHODS,
};

export function jsonResponse(body: unknown, status = 200, req?: Request): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...buildCorsHeaders(req),
      "Content-Type": "application/json",
    },
  });
}
