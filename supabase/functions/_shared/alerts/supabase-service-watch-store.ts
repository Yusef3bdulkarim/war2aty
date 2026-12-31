import type { SupabaseClient } from "npm:@supabase/supabase-js@2";

import { type AttemptRow, type ReportRow, summariseActivity } from "./service-activity.ts";
import type { ServiceWatchStore } from "./service-watch.ts";
import { createSupabaseOwnerAlertStore } from "./supabase-owner-alert-store.ts";

export function createSupabaseServiceWatchStore(client: SupabaseClient): ServiceWatchStore {
  const { claim, release } = createSupabaseOwnerAlertStore(client);

  return {
    claim,
    release,
    activitySince: async (since, now) => {
      const [attempts, reports] = await Promise.all([
        client
          .from("analysis_attempts")
          .select("user_id, status, error_code, created_at, expires_at")
          .gte("created_at", since.toISOString()),
        client
          .from("error_reports")
          .select("user_id, error_code, stage, app_version, reported_at")
          .gte("reported_at", since.toISOString()),
      ]);
      if (attempts.error) throw attempts.error;
      if (reports.error) throw reports.error;
      return summariseActivity(attempts.data as AttemptRow[], reports.data as ReportRow[], now);
    },
    lastFailureAlertAt: async () => {
      const { data, error } = await client
        .from("owner_alerts")
        .select("claimed_at")
        .like("kind", "papers_failing_%")
        .order("claimed_at", { ascending: false })
        .limit(1)
        .maybeSingle();
      if (error) throw error;
      return data === null ? null : new Date(data.claimed_at);
    },
  };
}
