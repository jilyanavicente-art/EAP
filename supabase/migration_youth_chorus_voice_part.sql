-- Youth Chorus voice part support
-- Run this once in Supabase SQL Editor for an existing project.
alter table public.registrations
  add column if not exists voice_part text;

alter table public.registrations
  drop constraint if exists registrations_voice_part_check;

alter table public.registrations
  add constraint registrations_voice_part_check
  check (voice_part is null or voice_part in ('Soprano', 'Alto', 'Tenor', 'Bass'));
