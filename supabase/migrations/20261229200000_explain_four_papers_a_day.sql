update public.app_runtime_config
   set value = '4'::jsonb
 where key = 'explain_daily_limit'
   and value = '5'::jsonb;
