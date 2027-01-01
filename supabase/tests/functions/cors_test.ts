import { assertEquals } from "jsr:@std/assert@1";
import { corsHeaders, handleOptions } from "../../functions/_shared/cors.ts";

Deno.test("cors headers allow the Supabase client headers", () => {
  const h = corsHeaders();
  assertEquals(h["Access-Control-Allow-Headers"], "authorization, x-client-info, apikey, content-type");
});

Deno.test("OPTIONS short-circuits with status 200 body", () => {
  const res = handleOptions(new Request("http://x", { method: "OPTIONS" }));
  assertEquals(res?.status, 200);
});

Deno.test("non-OPTIONS passes through as null", () => {
  const res = handleOptions(new Request("http://x", { method: "GET" }));
  assertEquals(res, null);
});
