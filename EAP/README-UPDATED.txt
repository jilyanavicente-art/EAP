EAPIHS STUDENT ORGANIZATION HUB — UPDATED WEBSITE

WHAT'S INCLUDED
- Existing public HTML/CSS club website retained.
- Header navigation uses Home, Clubs, Accomplishments, About.
- One shared Accomplishments page displays all club posts with one image, title, details, club, and date.\n- Club Officers tab lets admins add officer photos, names, and positions per club; edit officer name/position; and delete officers. Each club page loads its own officer list automatically.
- Registration form added to every individual club page.
- Youth Chorus and Campus Journalism are marked for admin approval (pending).
- Other clubs are automatically marked approved when their registration is submitted.
- Admin login/dashboard for registrations, approvals/rejections, manual official-member entries, club officers, accomplishments, announcements, and per-club registration open/close.
- Supabase SQL schema, row-level security policies, and image storage bucket setup.

IMPORTANT SETUP — DATABASE IS NOT CONNECTED UNTIL YOU DO THESE STEPS
1. Create a Supabase project at https://supabase.com/.
2. Open SQL Editor in Supabase and run supabase/setup.sql.
3. In Project Settings > API, copy the Project URL and publishable (or anon) key.
4. Paste them into js/supabase-config.js. Do NOT use the service_role key in website code.
5. In Supabase Authentication, create an admin user with email/password.
6. Copy that user's UUID from Authentication > Users.
7. In SQL Editor run:
   insert into public.admin_users (user_id) values ('YOUR-ADMIN-USER-UUID');
8. Serve the EAP folder through VS Code Live Server (or a web host). Do not open the HTML using file://.

ADMIN LOGIN
- Open admin.html.
- Sign in with the admin account you created in Supabase.
- Only UUIDs inserted into public.admin_users are authorized as admins.

REGISTRATION RULES
- A public registration is only accepted if that club's registration is open.
- Youth Chorus and Campus Journalism are inserted as pending and need admin approval.
- The other clubs are inserted as approved.
- Admin can manually add existing official members from Club Settings.
- A unique club + email rule prevents duplicate registration in the same club.

LITERACY ENGLISH CLUB
- The public display name is Literacy English.
- The club logo is assets/english.jpg (copied from the provided assets).

SECURITY NOTES
- Supabase Row Level Security policies protect registration lists and admin write operations.
- Never expose a Supabase service_role key in JavaScript.
- This is a front-end HTML/JS implementation using Supabase. For a production school deployment, add email verification, CAPTCHA/rate limiting, and confirm the school's data privacy/consent process before collecting student information.
\nOFFICER MANAGEMENT\n- In admin.html > Club Officers, choose the club, enter the officer name and position, and upload a profile picture.\n- Edit details or delete an officer from the Current Club Officers list. To replace an officer photo, delete the old record and add the officer again with the new photo.\n- Officer records use the same public Supabase Storage bucket as accomplishment images, in an officers/ folder.\n

INITIAL CLUB OFFICER ROSTER
1. The initial roster for SSLG, Y.E.S.O., Math, Red Cross Youth Council,
   Kabayani, Literacy English, Science, Campus Journalism, Boy Scouts, and BKD
   is included in supabase/setup.sql.
2. Officer portrait files are bundled under assets/officers/.
3. After connecting Supabase, run the updated supabase/setup.sql in SQL Editor.
   The roster inserts are safe to re-run and will not duplicate matching entries.
4. Ashlyne Gotiza (BKD) did not have a matching personal .jfif file in the
   uploaded ZIP. The BKD club image is used as a temporary placeholder.
5. The Math Club entry for Jeuel Faith F. Arrogante was listed without a role,
   so the role is displayed as "Officer (position not specified)".


ACCOMPLISHMENTS UPDATE
- Every club detail page now has sticky section navigation: Overview, Club Officers,
  Accomplishments, Benefits, and Registration. Registration scrolls to the form near
  the bottom of that club's page.
- Each club page loads accomplishments for that club from Supabase.
- The main Accomplishments page shows the club logo, accomplishment photo, title,
  date, and a View Details modal with the full description.
- One sample accomplishment per club is seeded in supabase/setup.sql (12 samples).
  Sample images use the existing club logo artwork as temporary placeholders.
- Admin can continue to upload additional accomplishments in Admin Dashboard >
  Accomplishments. Newly uploaded records appear on the main page and matching
  club page after refresh.
- Run the updated supabase/setup.sql in Supabase SQL Editor to add the sample
  accomplishment records and index. Existing data is retained; matching sample
  records will not be duplicated.


LATEST UPDATE - CAMPUS JOURNALISM AND YOUTH CHORUS
- Campus Journalism applications require admin approval and remain Pending until approved.
- Youth Chorus registration includes a required Voice Part dropdown (Soprano, Alto, Tenor, Bass).
- Admin Registrations table displays the selected Youth Chorus Voice Part.
- For an existing Supabase project, run supabase/migration_youth_chorus_voice_part.sql in SQL Editor.
