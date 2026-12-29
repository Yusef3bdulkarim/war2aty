import type { SupabaseClient } from "npm:@supabase/supabase-js@2";

import type { OwnerAlertStore } from "./owner-alerts.ts";

export function createSupabaseOwnerAlertStore(client: SupabaseClient): OwnerAlertStore {
  return {
    papersExplainedOn: async (day) => {
      const { data, error } = await client
        .from("global_analysis_usage_daily")
        .select("successful_count")
        .eq("usage_date", day)
        .maybeSingle();
      if (error) throw error;
      return data?.successful_count ?? null;
    },
    claim: async (day, kind) => {
      const { data, error } = await client
        .from("owner_alerts")
        .upsert({ alert_date: day, kind }, {
          onConflict: "alert_date,kind",
          ignoreDuplicates: true,
        })
        .select("kind");
      if (error) throw error;
      return data.length > 0;
    },
    release: async (day, kind) => {
      const { error } = await client
        .from("owner_alerts")
        .delete()
        .eq("alert_date", day)
        .eq("kind", kind);
      if (error) throw error;
    },
  };
}
