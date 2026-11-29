import assert from "node:assert/strict";
import { verifySupabaseUser } from "./verify_user.ts";

Deno.test("resolves the user from the Auth service with the caller JWT", async () => {
  const request: typeof fetch = async (url, init) => {
    assert.equal(String(url), "https://project.example/auth/v1/user");
    const headers = new Headers(init?.headers);
    assert.equal(headers.get("authorization"), "Bearer test.user.signature");
    assert.equal(headers.get("apikey"), "test-publishable-key");
    return Response.json({ id: "resolved-user" });
  };
  const uid = await verifySupabaseUser(
    "test.user.signature",
    new AbortController().signal,
    "https://project.example",
    "test-publishable-key",
    request,
  );
  assert.equal(uid, "resolved-user");
});

Deno.test("rejects malformed, invalid, and anonymous sessions", async () => {
  const verify = (token: string, request: typeof fetch) =>
    verifySupabaseUser(
      token,
      new AbortController().signal,
      "https://project.example",
      "test-publishable-key",
      request,
    );
  assert.equal(
    await verify("public-key", () => {
      throw new Error("Malformed bearer must be rejected locally");
    }),
    null,
  );
  assert.equal(
    await verify(
      "test.user.signature",
      async () => new Response(null, { status: 401 }),
    ),
    null,
  );
  assert.equal(
    await verify(
      "test.user.signature",
      async () => Response.json({ id: "anonymous-user", is_anonymous: true }),
    ),
    null,
  );
});
