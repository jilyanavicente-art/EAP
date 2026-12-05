-- EAPIHS Student Portal Authentication and Club Messaging
-- Run this after supabase/setup.sql in Supabase SQL Editor.
-- For immediate registration access, disable Authentication > Settings > Confirm email.

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  grade_level text,
  section text,
  lrn text unique,
  contact_number text,
  club_slug text references public.clubs(slug),
  role text not null default 'student' check (role in ('student','club_officer','super_admin')),
  officer_position text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.profiles add column if not exists is_active boolean not null default true;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'profiles_lrn_12_digits_check' and conrelid = 'public.profiles'::regclass) then
    alter table public.profiles add constraint profiles_lrn_12_digits_check check (lrn is null or lrn ~ '^[0-9]{12}$');
  end if;
end $$;

create table if not exists public.club_messages (
  id uuid primary key default gen_random_uuid(),
  club_slug text not null references public.clubs(slug) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  sender_name text not null,
  message text not null check (char_length(message) between 1 and 1500),
  created_at timestamptz not null default now()
);
create index if not exists club_messages_club_created_idx on public.club_messages(club_slug, created_at);

alter table public.profiles enable row level security;
alter table public.club_messages enable row level security;

drop policy if exists "Students create own student profile" on public.profiles;
create policy "Students create own student profile" on public.profiles
for insert to authenticated with check (user_id = auth.uid() and role = 'student');

drop policy if exists "Users read own profile" on public.profiles;
create policy "Users read own profile" on public.profiles
for select to authenticated using (user_id = auth.uid() or public.is_portal_admin());

drop policy if exists "Super admins manage profiles" on public.profiles;
create policy "Super admins manage profiles" on public.profiles
for all to authenticated using (public.is_portal_admin()) with check (public.is_portal_admin());

drop policy if exists "Members read messages for their assigned club" on public.club_messages;
create policy "Members read messages for their assigned club" on public.club_messages
for select to authenticated using (
  exists (select 1 from public.profiles p where p.user_id = auth.uid() and p.club_slug = club_messages.club_slug)
  or public.is_portal_admin()
);

drop policy if exists "Members send messages to their assigned club" on public.club_messages;
create policy "Members send messages to their assigned club" on public.club_messages
for insert to authenticated with check (
  sender_id = auth.uid()
  and exists (
    select 1 from public.profiles p
    where p.user_id = auth.uid()
      and p.club_slug = club_messages.club_slug
      and p.role in ('student','club_officer')
  )
);

drop policy if exists "Super admins manage club messages" on public.club_messages;
create policy "Super admins manage club messages" on public.club_messages
for all to authenticated using (public.is_portal_admin()) with check (public.is_portal_admin());

-- Club officer accounts are created separately in Supabase Authentication > Users.
-- Then register the officer's auth UUID here. Repeat once per officer login account.
-- Example:
-- insert into public.profiles (user_id, full_name, club_slug, role, officer_position)
-- values ('AUTH-USER-UUID', 'Officer Full Name', 'sslg', 'club_officer', 'President');
-- Use one login account per club officer. All authorized officers of a club can read/reply to its messages.

-- Existing old public application flow marked two clubs pending. New student portal registration
-- uses profiles and activates immediately; it does not use the old registrations table.

-- Enable realtime message events (safe to re-run).
do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='club_messages') then
    alter publication supabase_realtime add table public.club_messages;
  end if;
end $$;

-- Restrict dynamic club content to the authenticated member's assigned club or Super Admin.
drop policy if exists "Public can read accomplishments" on public.accomplishments;
drop policy if exists "Members read assigned club accomplishments" on public.accomplishments;
create policy "Members read assigned club accomplishments" on public.accomplishments
for select to authenticated using (
  exists (select 1 from public.profiles p where p.user_id = auth.uid() and p.club_slug = accomplishments.club_slug)
  or public.is_portal_admin()
);

drop policy if exists "Public can read club officers" on public.officers;
drop policy if exists "Members read assigned club officers" on public.officers;
create policy "Members read assigned club officers" on public.officers
for select to authenticated using (
  exists (select 1 from public.profiles p where p.user_id = auth.uid() and p.club_slug = officers.club_slug)
  or public.is_portal_admin()
);
