alter table public.error_reports
  drop constraint error_reports_stage_valid;

alter table public.error_reports
  add constraint error_reports_stage_valid
  check (stage is null or stage in ('capture', 'ocr', 'analyze', 'save', 'explain'));
