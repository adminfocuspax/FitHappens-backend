import { corsHeaders, handleOptions } from "../_shared/cors.ts";

// Daily quote with a built-in fallback. The frontend's quote service
// (quotesapi.prayushadhikari.com.np) was unreachable on 31 Dec 2026, so the
// app ships built-in lines; this proxy is the named replacement the roadmap
// asks for: one cacheable endpoint, same shape, never an outage.

const BUILT_INS = [
  "Small steps every day add up to big change.",
  "You don't have to be perfect, just consistent.",
  "Take care of your body; it's the only place you have to live.",
];

const UPSTREAM = Deno.env.get("QUOTE_UPSTREAM") ?? "";

Deno.serve(async (req) => {
  const preflight = handleOptions(req);
  if (preflight) return preflight;
  const headers = { ...corsHeaders(), "Content-Type": "application/json" };

  try {
    if (UPSTREAM) {
      const res = await fetch(UPSTREAM, { signal: AbortSignal.timeout(4000) });
      if (res.ok) {
        const data = await res.json();
        return new Response(JSON.stringify(data), { headers });
      }
    }
  } catch {
    // Fall through to the built-in line.
  }

  const day = Math.floor(Date.now() / 86_400_000);
  return new Response(
    JSON.stringify({ quote: BUILT_INS[day % BUILT_INS.length], fallback: true }),
    { headers },
  );
});
