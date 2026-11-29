import { RequestError } from "./handler.ts";

export async function verifySupabaseUser(
  token: string,
  signal: AbortSignal,
  url: string | undefined,
  apiKey: string | undefined,
  request: typeof fetch = fetch,
): Promise<string | null> {
  if (!url || !apiKey) {
    throw new RequestError(503, "auth_not_configured");
  }
  if (!/^[\w-]+\.[\w-]+\.[\w-]+$/.test(token)) return null;

  const response = await request(new URL("/auth/v1/user", url), {
    headers: { apikey: apiKey, Authorization: `Bearer ${token}` },
    signal,
  });
  if ([400, 401, 403].includes(response.status)) return null;
  if (!response.ok) throw new RequestError(503, "auth_unavailable");

  const user = await response.json() as {
    id?: unknown;
    is_anonymous?: boolean;
  };
  return typeof user.id === "string" && user.id.length > 0 &&
      user.is_anonymous !== true
    ? user.id
    : null;
}
