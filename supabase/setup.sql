-- EAPIHS Student Organization Hub - Supabase setup
-- Run this entire script in Supabase SQL Editor.

create extension if not exists pgcrypto;

create table if not exists public.clubs (
  slug text primary key,
  name text not null,
  is_open boolean not null default true,
  created_at timestamptz not null default now()
);

insert into public.clubs (slug,name,is_open) values
('sslg','SSLG',true),
('bkd','Barkada Kontra Droga',true),
('boy-scouts','Boy Scouts',true),
('campus-journalism','Campus Journalism',true),
('literacy-english','Literacy English',true),
('filipino','Filipino Club',true),
('kabayani','Kabayani Club',true),
('math','Math Club',true),
('red-cross-youth','Red Cross Youth',true),
('science','Science Club',true),
('yeso','Y.E.S.O.',true),
('youth-chorus','Youth Chorus',true)
on conflict (slug) do update set name=excluded.name;

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create or replace function public.is_portal_admin()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists(select 1 from public.admin_users where user_id = auth.uid());
$$;

create table if not exists public.registrations (
  id uuid primary key default gen_random_uuid(),
  club_slug text not null references public.clubs(slug),
  student_name text not null,
  section text not null,
  email text not null,
  voice_part text check (voice_part in ('Soprano','Alto','Tenor','Bass')),
  status text not null check (status in ('pending','approved','rejected')),
  source text not null default 'public' check (source in ('public','admin')),
  created_at timestamptz not null default now()
);
alter table public.registrations add column if not exists voice_part text;
create unique index if not exists registrations_club_email_unique
on public.registrations (club_slug, lower(email));

create table if not exists public.accomplishments (
  id uuid primary key default gen_random_uuid(),
  club_slug text not null references public.clubs(slug),
  title text not null,
  description text not null,
  event_date date not null,
  image_url text not null,
  storage_path text,
  created_at timestamptz not null default now()
);

create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  posted_date date not null,
  created_at timestamptz not null default now()
);

alter table public.clubs enable row level security;
alter table public.admin_users enable row level security;
alter table public.registrations enable row level security;
alter table public.accomplishments enable row level security;
alter table public.announcements enable row level security;

drop policy if exists "Public can read clubs" on public.clubs;
create policy "Public can read clubs" on public.clubs for select using (true);
drop policy if exists "Admins manage clubs" on public.clubs;
create policy "Admins manage clubs" on public.clubs for all to authenticated using (public.is_portal_admin()) with check (public.is_portal_admin());

drop policy if exists "Admins can read own admin record" on public.admin_users;
create policy "Admins can read own admin record" on public.admin_users for select to authenticated using (user_id = auth.uid());

drop policy if exists "Public can submit registration" on public.registrations;
create policy "Public can submit registration" on public.registrations for insert to anon, authenticated
with check (
  status = case when club_slug in ('campus-journalism','youth-chorus') then 'pending' else 'approved' end
  and source = 'public'
  and exists(select 1 from public.clubs c where c.slug = club_slug and c.is_open = true)
);
drop policy if exists "Admins manage registrations" on public.registrations;
create policy "Admins manage registrations" on public.registrations for all to authenticated using (public.is_portal_admin()) with check (public.is_portal_admin());

drop policy if exists "Public can read accomplishments" on public.accomplishments;
create policy "Public can read accomplishments" on public.accomplishments for select using (true);
drop policy if exists "Admins manage accomplishments" on public.accomplishments;
create policy "Admins manage accomplishments" on public.accomplishments for all to authenticated using (public.is_portal_admin()) with check (public.is_portal_admin());

drop policy if exists "Public can read announcements" on public.announcements;
create policy "Public can read announcements" on public.announcements for select using (true);
drop policy if exists "Admins manage announcements" on public.announcements;
create policy "Admins manage announcements" on public.announcements for all to authenticated using (public.is_portal_admin()) with check (public.is_portal_admin());

-- Public image viewing; only authenticated admins may upload/delete.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('accomplishment-images','accomplishment-images',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public=true, file_size_limit=5242880,
allowed_mime_types=array['image/jpeg','image/png','image/webp'];

drop policy if exists "Public can view accomplishment images" on storage.objects;
create policy "Public can view accomplishment images" on storage.objects for select using (bucket_id='accomplishment-images');
drop policy if exists "Admins upload accomplishment images" on storage.objects;
create policy "Admins upload accomplishment images" on storage.objects for insert to authenticated
with check (bucket_id='accomplishment-images' and public.is_portal_admin());
drop policy if exists "Admins update accomplishment images" on storage.objects;
create policy "Admins update accomplishment images" on storage.objects for update to authenticated
using (bucket_id='accomplishment-images' and public.is_portal_admin())
with check (bucket_id='accomplishment-images' and public.is_portal_admin());
drop policy if exists "Admins delete accomplishment images" on storage.objects;
create policy "Admins delete accomplishment images" on storage.objects for delete to authenticated
using (bucket_id='accomplishment-images' and public.is_portal_admin());

-- After creating the first admin user in Supabase Authentication > Users,
-- copy that user's UUID and run this statement:
-- insert into public.admin_users (user_id) values ('PASTE-AUTH-USER-UUID-HERE');


-- CLUB OFFICERS
create table if not exists public.officers (
  id uuid primary key default gen_random_uuid(),
  club_slug text not null references public.clubs(slug) on delete cascade,
  officer_name text not null,
  position text not null,
  image_url text not null,
  storage_path text,
  created_at timestamptz not null default now()
);
alter table public.officers enable row level security;
drop policy if exists "Public can read club officers" on public.officers;
create policy "Public can read club officers" on public.officers for select using (true);
drop policy if exists "Admins manage club officers" on public.officers;
create policy "Admins manage club officers" on public.officers for all to authenticated
using (public.is_portal_admin()) with check (public.is_portal_admin());


-- INITIAL CLUB OFFICER ROSTER
-- Portraits are bundled in assets/officers/ and are referenced by relative path.
-- Safe to re-run: the unique index and ON CONFLICT prevent duplicate roster entries.
create unique index if not exists officers_club_name_position_unique
on public.officers (club_slug, officer_name, position);

insert into public.officers (club_slug, officer_name, position, image_url, storage_path)
values
('sslg', 'Chelsea Joy Antipolo', 'President', 'assets/officers/SSLG/chelseajoyantipolo.jfif', null),
('sslg', 'Dominic Pirolino', 'Vice President', 'assets/officers/SSLG/dominicpirolino.jfif', null),
('sslg', 'Khate Batino', 'Secretary', 'assets/officers/SSLG/khatebatino.jfif', null),
('sslg', 'Lawrence Anthony Vergara', 'Treasurer', 'assets/officers/SSLG/lawrenceanthonyvergara.jfif', null),
('sslg', 'Angelian Montefalcon', 'Auditor', 'assets/officers/SSLG/angelianmontefalcon.jfif', null),
('sslg', 'Jewel Frecios Capacite', 'Public Information Officer', 'assets/officers/SSLG/jewelfrecioscapacite.jfif', null),
('sslg', 'Khayla Mae Batino', 'Protocol Officer', 'assets/officers/SSLG/khaylamaebatino.jfif', null),
('sslg', 'Janine Boaquinan', 'Grade 7 Representative', 'assets/officers/SSLG/janineboaquinan.jfif', null),
('sslg', 'Ezkhiel Emoy', 'Grade 7 Representative', 'assets/officers/SSLG/ezkhielemoy.jfif', null),
('sslg', 'Rustom Vergara', 'Grade 8 Representative', 'assets/officers/SSLG/rustomvergara.jfif', null),
('sslg', 'Jhezreel Basco', 'Grade 8 Representative', 'assets/officers/SSLG/jhezreelbasco.jfif', null),
('sslg', 'Jannaika Tolentino', 'Grade 9 Representative', 'assets/officers/SSLG/jannaikatolentino.jfif', null),
('sslg', 'Franchezka Sandagan', 'Grade 9 Representative', 'assets/officers/SSLG/franchezkasandagan.jfif', null),
('sslg', 'Princess Resurreccion', 'Grade 10 Representative', 'assets/officers/SSLG/princessresurreccion.jfif', null),
('sslg', 'Hanna Callie Yalo', 'Grade 10 Representative', 'assets/officers/SSLG/hannacailieyalo.jfif', null),
('sslg', 'Jude Matthew Martin', 'Grade 11 Representative', 'assets/officers/SSLG/judematthewmartin.jfif', null),
('sslg', 'Ayeshia Alberca', 'Grade 11 Representative', 'assets/officers/SSLG/ayeshiaalberca.jfif', null),
('sslg', 'Maribel Gabac', 'Grade 12 Representative', 'assets/officers/SSLG/maribelgabac.jfif', null),
('sslg', 'Stacy Alacantara', 'Grade 12 Representative', 'assets/officers/SSLG/stacyalacantara.jfif', null),
('yeso', 'Fae Nicole Diomangay', 'President', 'assets/officers/yes-o/faenicolediomangay.jfif', null),
('yeso', 'Emem Videna', 'Vice President', 'assets/officers/yes-o/ememvidena.jfif', null),
('yeso', 'Zhayreen Madriaga', 'Secretary', 'assets/officers/yes-o/zhayreenmadriaga.jfif', null),
('yeso', 'Sharon Samudio', 'Treasurer', 'assets/officers/yes-o/sharonsamudio.jfif', null),
('yeso', 'Ji Luna', 'Auditor', 'assets/officers/yes-o/jiluna.jfif', null),
('yeso', 'Trishia Mae Dominguez', 'Public Information Officer', 'assets/officers/yes-o/trishiamaedominguez.jfif', null),
('yeso', 'Leigh Traba', 'Peace Officer', 'assets/officers/yes-o/leightraba.jfif', null),
('yeso', 'Jamir Achilles San Joaquin', 'Grade 8 Representative', 'assets/officers/yes-o/jamirachillessanjoaquin.jfif', null),
('yeso', 'Hero Crislogo', 'Grade 8 Representative', 'assets/officers/yes-o/herocrislogo.jfif', null),
('yeso', 'Brix Bolano', 'Grade 9 Representative', 'assets/officers/yes-o/brixbolano.jfif', null),
('yeso', 'Vinice Almendras', 'Grade 9 Representative', 'assets/officers/yes-o/vinicealmendras.jfif', null),
('yeso', 'Princess De Leon', 'Grade 10 Representative', 'assets/officers/yes-o/princessdeleon.jfif', null),
('yeso', 'Gabrielle Panganiban', 'Grade 10 Representative', 'assets/officers/yes-o/gabriellepanganiban.jfif', null),
('yeso', 'Jelian Cabasag', 'Grade 11 Representative', 'assets/officers/yes-o/jeliancabasag.jfif', null),
('yeso', 'Danica Umandal', 'Grade 11 Representative', 'assets/officers/yes-o/danicaumandal.jfif', null),
('yeso', 'Rihana Ogatis', 'Grade 12 Representative', 'assets/officers/yes-o/rihanaogatis.jfif', null),
('yeso', 'Camille Giron', 'Grade 12 Representative', 'assets/officers/yes-o/camillegiron.jfif', null),
('math', 'Jeuel Faith F. Arrogante', 'Officer (position not specified)', 'assets/officers/math/jeuelfaitharrogante.jfif', null),
('math', 'Louise Bianaca L. Binayog', 'Vice President', 'assets/officers/math/louisebianacabinayog.jfif', null),
('math', 'Nadine Necesito', 'Secretary', 'assets/officers/math/nadinenecesito.jfif', null),
('math', 'Princess Reign Juangco', 'Assistant Secretary', 'assets/officers/math/princessreignjuangco.jfif', null),
('math', 'Alexa Gwen C. Dela Cruz', 'Treasurer', 'assets/officers/math/alexagwendelacruz.jfif', null),
('math', 'Nashtalgia Mapula', 'Assistant Treasurer', 'assets/officers/math/nashtaligiamapula.jfif', null),
('math', 'Mark Daniel Macatangay', 'Auditor', 'assets/officers/math/markdanielmacatangay.jfif', null),
('math', 'Lawrence Remoquillo', 'Assistant Auditor', 'assets/officers/math/lawrenceremoquillo.jfif', null),
('math', 'Joice Dilliosa', 'Public Information Officer', 'assets/officers/math/joicedilliosa.jfif', null),
('math', 'Briana Irinco', 'Public Information Officer', 'assets/officers/math/brianairinco.jfif', null),
('math', 'Jazzy Felicity Cortez', 'Protocol Officer', 'assets/officers/math/jazzyfelicitycortez.jfif', null),
('math', 'Jillian Kate Ramirez', 'Grade 7 Representative', 'assets/officers/math/jilliankateramirez.jfif', null),
('math', 'Farrah Shantal D. Ramos', 'Grade 8 Representative', 'assets/officers/math/farrahshantalramos.jfif', null),
('math', 'Eura Jean Areglo', 'Grade 9 Representative', 'assets/officers/math/eurajeanareglo.jfif', null),
('math', 'King Tristan Ares Eusobio', 'Grade 9 Representative', 'assets/officers/math/kingtristanareseusebio.jfif', null),
('math', 'Christian Melvin Reyes', 'Grade 10 Representative', 'assets/officers/math/christianmelvinreyes.jfif', null),
('math', 'Ma Lean Rose Yanson', 'Grade 10 Representative', 'assets/officers/math/maleanroseyanson.jfif', null),
('math', 'Adrian Gabriel Irinco', 'Grade 11 Representative', 'assets/officers/math/adriangabrielirinco.jfif', null),
('math', 'Hyzel Nueva', 'Grade 11 Representative', 'assets/officers/math/hyzelnueva.jfif', null),
('math', 'Ajay Jariol', 'Grade 12 Representative', 'assets/officers/math/ajayjariol.jfif', null),
('red-cross-youth', 'Rain Roque', 'President', 'assets/officers/red-cross-youth/rainroque.jfif', null),
('red-cross-youth', 'Jyrine Luceno', 'Vice President', 'assets/officers/red-cross-youth/jyrineluceno.jfif', null),
('red-cross-youth', 'Princess Fortunato', 'Secretary', 'assets/officers/red-cross-youth/princessfortunato.jfif', null),
('red-cross-youth', 'Jelo Rapirap', 'Assistant Secretary', 'assets/officers/red-cross-youth/jelorapirap.jfif', null),
('red-cross-youth', 'Rhian Sagales', 'Treasurer', 'assets/officers/red-cross-youth/rhiansagales.jfif', null),
('red-cross-youth', 'Jhanuz Ame', 'Assistant Treasurer', 'assets/officers/red-cross-youth/jhanuzame.jfif', null),
('red-cross-youth', 'Jubail Jainga', 'Auditor', 'assets/officers/red-cross-youth/jubailjainga.jfif', null),
('red-cross-youth', 'Erica Cabansag', 'Public Relations Officer', 'assets/officers/red-cross-youth/ericacabansag.jfif', null),
('red-cross-youth', 'Nadine Ogerio', 'Assistant Public Relations Officer', 'assets/officers/red-cross-youth/nadineogerio.jfif', null),
('red-cross-youth', 'Bea Dejano', 'Public Information Officer', 'assets/officers/red-cross-youth/beadejano.jfif', null),
('kabayani', 'Princess Kim Audrey Jetomo', 'President', 'assets/officers/kabayani/princesskimaudreyjetomo.jfif', null),
('kabayani', 'Joseph Rusell Bondoc', 'Vice President', 'assets/officers/kabayani/josephrusellbondoc.jfif', null),
('kabayani', 'Lucy Soco', 'Secretary', 'assets/officers/kabayani/lucysoco.jfif', null),
('kabayani', 'Raychelle Bustamante', 'Treasurer', 'assets/officers/kabayani/raychellebustamante.jfif', null),
('kabayani', 'Chriz Matthew Angeles', 'Auditor', 'assets/officers/kabayani/chrizmatthewangeles.jfif', null),
('kabayani', 'Guil Joshua Morante', 'Public Information Officer', 'assets/officers/kabayani/guiljoshuamorante.jfif', null),
('kabayani', 'Nikko Jr. Nicolas', 'Protocol Officer', 'assets/officers/kabayani/nikkojr.nicolas.jfif', null),
('kabayani', 'Shane Ashley Tobiaso', 'Grade 8 Representative', 'assets/officers/kabayani/shaneashleytobiaso.jfif', null),
('kabayani', 'Ethan Cedrick Parayno', 'Grade 8 Representative', 'assets/officers/kabayani/ethancedrickparayno.jfif', null),
('kabayani', 'Cubol Reinalyn Keia', 'Grade 9 Representative', 'assets/officers/kabayani/cubolreinalynkeia.jfif', null),
('kabayani', 'Aaliyah Estebat', 'Grade 9 Representative', 'assets/officers/kabayani/aaliyahestebat.jfif', null),
('kabayani', 'Jhiro Credo', 'Grade 10 Representative', 'assets/officers/kabayani/jhirocredo.jfif', null),
('kabayani', 'Sydney Claire Galang', 'Grade 10 Representative', 'assets/officers/kabayani/sydneyclairegalang.jfif', null),
('kabayani', 'Zhania Anexa Bawar', 'Grade 11 Representative', 'assets/officers/kabayani/zhaniaanexabawar.jfif', null),
('kabayani', 'Unica Disalungan', 'Grade 12 Representative', 'assets/officers/kabayani/unicadisalungan.jfif', null),
('kabayani', 'Mailyn Buca', 'Grade 12 Representative', 'assets/officers/kabayani/mailynbuca.jfif', null),
('literacy-english', 'Anne Gonzales', 'President', 'assets/officers/english/annegonzales.jfif', null),
('literacy-english', 'Sofia Gurina', 'Vice President', 'assets/officers/english/sofiagurina.jfif', null),
('literacy-english', 'Chryzler Eurich Cauba', 'Secretary', 'assets/officers/english/chryzlereurichcauba.jfif', null),
('literacy-english', 'Juliana Claire Perez', 'Treasurer', 'assets/officers/english/julianaclaireperez.jfif', null),
('literacy-english', 'Sunshine Castillo', 'Auditor', 'assets/officers/english/sunshinecastillo.jfif', null),
('literacy-english', 'Lance Adamas', 'Public Information Officer', 'assets/officers/english/lanceadamas.jfif', null),
('literacy-english', 'Anne Natalie Arquiza', 'Protocol Officer', 'assets/officers/english/annenataliearquiza.jfif', null),
('literacy-english', 'Mhea Emboltorio', 'Grade 8 Representative', 'assets/officers/english/mheaemboltorio.jfif', null),
('science', 'Sean Carlos Agustin', 'President', 'assets/officers/science/seancarlosagustin.jfif', null),
('science', 'Sophia Buenafrancisca', 'Vice President (Life Sciences)', 'assets/officers/science/sophiabuenafrancisca.jfif', null),
('science', 'Arjay Castro', 'Vice President (Physical Sciences)', 'assets/officers/science/arjaycastro.jfif', null),
('science', 'Raiza Colleen Natividad', 'Chairman (Representative)', 'assets/officers/science/raizacolleennatividad.jfif', null),
('science', 'Kim Gian Santiaguel', 'Chairman (Communication & Publicity)', 'assets/officers/science/kimgiansantiaguel.jfif', null),
('science', 'Juliana Madarang', 'Chairman (Content & Creatives)', 'assets/officers/science/julianamadarang.jfif', null),
('science', 'Xyruz Dave Catiis', 'Treasurer', 'assets/officers/science/xyruzdavecatiis.jfif', null),
('campus-journalism', 'Zoham Royce Asistido', 'Editor-in-Chief', 'assets/officers/campusjournalism/zohamroyceasistido.jfif', null),
('campus-journalism', 'Tresha Anne I. Amang', 'Associate Editor', 'assets/officers/campusjournalism/treshaanneamang.jfif', null),
('campus-journalism', 'Julie Anne M. Sabandal', 'Associate Editor', 'assets/officers/campusjournalism/julieannsabandal.jfif', null),
('campus-journalism', 'Princess Audrey Jetomo', 'Managing Editor', 'assets/officers/campusjournalism/princessaudreyjetomo.jfif', null),
('campus-journalism', 'James Balaguer', 'Managing Editor', 'assets/officers/campusjournalism/jamesbalaguer.jfif', null),
('boy-scouts', 'Cj Poblete', 'President', 'assets/officers/boyscouts/cjpoblete.jfif', null),
('boy-scouts', 'Chris Biason', 'Vice President', 'assets/officers/boyscouts/chrisbiason.jfif', null),
('boy-scouts', 'Riana Ramos', 'Secretary', 'assets/officers/boyscouts/rianaramos.jfif', null),
('boy-scouts', 'Sabel Salazar', 'Treasurer', 'assets/officers/boyscouts/sabelsalazar.jfif', null),
('boy-scouts', 'Clark Pontaneles', 'Quarter Master', 'assets/officers/boyscouts/clarkpontaneles.jfif', null),
('boy-scouts', 'Khristalyn Ricafort', 'Cheerleader', 'assets/officers/boyscouts/khristalynricafort.jfif', null),
('bkd', 'Febby Grace N. Griño', 'President', 'assets/officers/bkd/febbygracegorino.jfif', null),
('bkd', 'Denise C. Cunanan', 'Vice President', 'assets/officers/bkd/denisecunanan.jfif', null),
('bkd', 'Mika Ella Nicole Robrigado', 'Secretary', 'assets/officers/bkd/mikaellanicolerobrigado.jfif', null),
('bkd', 'Mico B. Emboltorio', 'Auditor', 'assets/officers/bkd/micoemboltorio.jfif', null),
('bkd', 'Anthony Kianne Viña', 'Treasurer', 'assets/officers/bkd/anthonykiannevina.jfif', null),
('bkd', 'Ashlyne Gotiza', 'P.I.O', 'assets/bkd.jpg', null),
('bkd', 'Marcjhian Dua', 'Grade 7 Representative', 'assets/officers/bkd/marcjhiandua.jfif', null),
('bkd', 'Caithlyn Dua', 'Grade 7 Representative', 'assets/officers/bkd/caithlyndua.jfif', null),
('bkd', 'Queichelle Calma', 'Grade 8 Representative', 'assets/officers/bkd/quiechellecalma.jfif', null),
('bkd', 'Blane Kendra Ramo', 'Grade 8 Representative', 'assets/officers/bkd/blanekendraramo.jfif', null),
('bkd', 'Rheannah Imperial', 'Grade 11 Representative', 'assets/officers/bkd/rheannahimperial.jfif', null),
('bkd', 'Arince Hailey G. Alcantara', 'Grade 12 Representative', 'assets/officers/bkd/arincehaileyalcantara.jfif', null),
('bkd', 'Mareymae Micolob', 'Grade 12 Representative', 'assets/officers/bkd/mareymaemicolob.jfif', null)
on conflict (club_slug, officer_name, position) do nothing;


-- SAMPLE ACCOMPLISHMENTS: one editable sample entry per club.
-- These use the existing club logo image as a temporary sample image.
-- Replace with real event photos by publishing a new accomplishment in Admin.
create unique index if not exists accomplishments_club_title_date_unique
on public.accomplishments (club_slug, title, event_date);

insert into public.accomplishments
  (club_slug, title, description, event_date, image_url, storage_path)
values
  ('sslg', 'Student Leadership and Service Activity', 'SSLG members participated in a school leadership and service activity, demonstrating teamwork, responsibility, and student involvement.', '2026-10-15', 'assets/sslg.jpg', null),
  ('bkd', 'Drug-Free Awareness Campaign', 'BKD members conducted an awareness activity promoting healthy choices, positive friendships, and a drug-free lifestyle.', '2026-10-15', 'assets/bkd.jpg', null),
  ('boy-scouts', 'Scouting Skills and Teamwork Activity', 'Boy Scouts took part in a skills-building activity focused on teamwork, discipline, preparedness, and community service.', '2026-10-15', 'assets/boy-scouts.jpg', null),
  ('campus-journalism', 'Campus Journalism Workshop', 'Campus journalists joined a workshop to strengthen news writing, responsible reporting, editing, and communication skills.', '2026-10-15', 'assets/campus-journalism.jpg', null),
  ('literacy-english', 'English Literacy and Reading Activity', 'Literacy English members organized a reading and language activity to encourage communication, comprehension, and confidence.', '2026-10-15', 'assets/english.jpg', null),
  ('filipino', 'Pagpapahalaga sa Wikang Filipino', 'Filipino Club members took part in an activity celebrating Filipino language, culture, and creative expression.', '2026-10-15', 'assets/filipino.jpg', null),
  ('kabayani', 'Cultural Awareness and Community Activity', 'Kabayani Club members participated in a cultural and community activity that promotes respect, cooperation, and civic awareness.', '2026-10-15', 'assets/kabayani.jpg', null),
  ('math', 'Mathematics Challenge Activity', 'Math Club members joined a mathematics challenge to develop problem-solving, logical reasoning, and collaboration.', '2026-10-15', 'assets/math.jpg', null),
  ('red-cross-youth', 'First Aid and Safety Awareness Activity', 'Red Cross Youth members participated in a safety-awareness activity focused on preparedness, first aid, and helping others.', '2026-10-15', 'assets/red-cross-youth.jpg', null),
  ('science', 'Science Learning and Discovery Activity', 'Science Club members joined a hands-on learning activity that encouraged curiosity, observation, and scientific thinking.', '2026-10-15', 'assets/science.jpg', null),
  ('yeso', 'Environmental Awareness Campaign', 'Y.E.S.O. members participated in an environmental activity promoting sustainability, cleanliness, and care for the school community.', '2026-10-15', 'assets/yeso.jpg', null),
  ('youth-chorus', 'Choral Performance and Practice', 'Youth Chorus members took part in a music and performance activity that developed vocal skills, discipline, and teamwork.', '2026-10-15', 'assets/youth-chorus.jpg', null)
on conflict (club_slug, title, event_date) do nothing;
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
