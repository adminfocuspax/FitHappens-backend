import { createClient } from "npm:@supabase/supabase-js@2";
import { corsHeaders, handleOptions } from "../_shared/cors.ts";

// Full user data export (JSON). Feeds the Backup section the roadmap lists as
// open (JSON export/import): the frontend downloads this file as the export,
// and re-imports it through the normal sync upserts. Read-only; no bulk
// import endpoint, so a bad file can never overwrite the server in one shot.

const TABLES = [
  "profiles",
  "categories",
  "exercises",
  "exercise_attachments",
  "exercise_groups",
  "exercise_group_items",
  "walk_presets",
  "workout_weeks",
  "plan_days",
  "plan_items",
  "workouts",
  "workout_entries",
  "walk_sessions",
  "day_records",
  "foods",
  "meal_groups",
  "meal_group_items",
  "eating_times",
  "meal_plans",
  "meal_logs",
  "meal_log_foods",
  "commitments",
  "commitment_logs",
  "schedules",
  "routines_legacy",
  "legacy_food_entries",
] as const;

Deno.serve(async (req) => {
  const preflight = handleOptions(req);
  if (preflight) return preflight;
  const headers = { ...corsHeaders(), "Content-Type": "application/json" };

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { global: { headers: { Authorization: req.headers.get("Authorization")! } } },
  );

  const { data: { user }, error: authError } = await supabase.auth.getUser();
  if (authError || !user) {
    return new Response(JSON.stringify({ error: "unauthorized" }), { status: 401, headers });
  }

  const out: Record<string, unknown> = { version: 1, exportedAt: new Date().toISOString() };
  for (const table of TABLES) {
    const { data, error } = await supabase.from(table).select("*");
    if (error) {
      return new Response(JSON.stringify({ error: `export failed: ${table}` }), { status: 500, headers });
    }
    out[table] = data;
  }
  return new Response(JSON.stringify(out), { headers });
});
