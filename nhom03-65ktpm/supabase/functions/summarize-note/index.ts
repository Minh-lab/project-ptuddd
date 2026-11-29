import { createHandler, type Mode, RequestError } from "./handler.ts";
import { verifySupabaseUser } from "./verify_user.ts";

const geminiSecretName = Deno.env.get("GEMINI_SECRET_NAME");
const geminiKey = geminiSecretName
  ? Deno.env.get(geminiSecretName)
  : Deno.env.get("GEMINI_API_KEY") || Deno.env.get("GEMINI_KEY");
const model = Deno.env.get("GEMINI_MODEL") ?? "gemini-3.5-flash-lite";
const supabaseUrl = Deno.env.get("SUPABASE_URL");
const serverKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const quizSchema = {
  type: "object",
  required: ["quiz"],
  properties: {
    quiz: {
      type: "array",
      minItems: 5,
      maxItems: 5,
      items: {
        type: "object",
        required: ["question", "options", "correctIndex", "explanation"],
        properties: {
          question: { type: "string" },
          options: {
            type: "array",
            minItems: 4,
            maxItems: 4,
            items: { type: "string" },
          },
          correctIndex: { type: "integer", minimum: 0, maximum: 3 },
          explanation: { type: "string" },
        },
      },
    },
  },
};

const authKey = Deno.env.get("SUPABASE_ANON_KEY") ?? serverKey;

function verifyUser(
  token: string,
  signal: AbortSignal,
): Promise<string | null> {
  return verifySupabaseUser(token, signal, supabaseUrl, authKey);
}

async function consumeQuota(
  uid: string,
  signal: AbortSignal,
): Promise<boolean> {
  if (!geminiKey || !serverKey || !supabaseUrl) {
    throw new RequestError(503, "summary_not_configured");
  }
  const response = await fetch(
    new URL("/rest/v1/rpc/consume_summary_quota", supabaseUrl),
    {
      method: "POST",
      headers: {
        apikey: serverKey,
        Authorization: `Bearer ${serverKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ p_user_id: uid }),
      signal,
    },
  );
  if (!response.ok) throw new RequestError(503, "quota_unavailable");
  return await response.json() === true;
}

async function generate(
  instruction: string,
  note: string,
  signal: AbortSignal,
  mode: Mode,
): Promise<string> {
  const response = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${
      encodeURIComponent(model)
    }:generateContent`,
    {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": geminiKey!,
      },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: instruction }] },
        contents: [{ role: "user", parts: [{ text: note }] }],
        generationConfig: mode === "quiz"
          ? {
            maxOutputTokens: 3000,
            responseMimeType: "application/json",
            responseJsonSchema: quizSchema,
          }
          : { maxOutputTokens: 3000 },
      }),
      signal,
    },
  );
  if (!response.ok) {
    const failure = await response.json().catch(() => null) as {
      error?: { details?: { reason?: string }[] };
    } | null;
    const reason = failure?.error?.details?.find((detail) => detail.reason)
      ?.reason;
    const googleReason = reason && /^[A-Z_]{1,64}$/.test(reason)
      ? reason
      : "unknown";
    console.warn(`Gemini request failed (${response.status}, ${googleReason})`);
    if (response.status === 429) throw new RequestError(429, "quota_exceeded");
    throw new RequestError(502, "gemini_unavailable");
  }
  const result = await response.json() as {
    candidates?: {
      content?: { parts?: { text?: string; thought?: boolean }[] };
    }[];
  };
  return result.candidates?.[0]?.content?.parts
    ?.filter((part) => !part.thought && typeof part.text === "string")
    .map((part) => part.text)
    .join("") ?? "";
}

Deno.serve(createHandler({ verifyUser, consumeQuota, generate, model }));
