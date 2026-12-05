EAPIHS STUDENT ORGANIZATION HUB — STUDENT PORTAL UPDATE

WHAT CHANGED
- Rebuilt index.html as a public landing page. It no longer displays the 12 club cards or an Explore Clubs section.
- Public landing page has Sign Up and Sign In links, a short introduction, benefits, and latest announcements with a View Details modal.
- Removed school contact information from all website footers.
- Added student registration fields: full name, grade level, section, 12-digit LRN, contact number, assigned club, email, and password.
- Registration activates immediately after account creation. The student is sent to Sign In after registration.
- Added Student Dashboard with student profile, assigned club, announcements, club-specific FAQs, and Chat with Officer.
- Students can access only the club assigned during registration. Direct navigation to another club detail page redirects to the dashboard.
- Added three FAQs per club for all 12 clubs.
- Chat is scoped to the assigned club. Any active officer account assigned to that same club can read and reply. Supabase Realtime is enabled for new messages by the migration.
- Added Super Admin Officer Accounts tab. Super Admin can assign a Supabase Auth user to a club, set the officer position, and deactivate/reactivate that officer profile.
- Officer lists are ordered hierarchically: President, Vice President, Secretary, Treasurer, Auditor, PIO, other officers, then grade-level representatives. They are not alphabetized.
- Added PWA manifest and service worker for caching the portal shell and previously visited same-origin pages.
- Added offline notice and a cached FAQ fallback using the signed-in session's limited user metadata.

IMPORTANT LIMITATIONS
- The ZIP does not contain actual ready-to-use passwords or newly provisioned Supabase Auth users. For security, passwords must be created by the account holder or by an authorized administrator in Supabase Authentication.
- Real-time chat, sign in, new registrations, profile/database access, and announcement updates require internet. Offline mode is limited to cached page assets and FAQs after the app has been loaded online.
- The static HTML page guard is a user-experience restriction. Database records are protected with Supabase Row Level Security. For a production-grade school deployment, use server-side routing/middleware for all protected pages and have the school review privacy, consent, and retention requirements before collecting LRN and contact details.

SETUP — EXISTING SUPABASE PROJECT
1. Back up the existing project/database before changing policies.
2. Open Supabase Dashboard → SQL Editor.
3. Run supabase/migration_student_portal_auth.sql. (For a brand-new database, supabase/setup.sql includes the same student portal schema.)
4. In Authentication → Settings, turn OFF Confirm email if the school requires immediate access after registration. With email confirmation enabled, Supabase will not create an active browser session at sign-up and immediate sign-in is not possible.
5. In Authentication → URL Configuration, add the deployed website URL to Site URL and Redirect URLs. Include the reset-password.html URL if password recovery is used.
6. Ensure the club_messages table is included in Supabase Realtime publication. The migration adds it when the supabase_realtime publication exists.
7. Deploy the EAP folder to a static host (GitHub Pages, Netlify, or another HTTPS host). Service workers require HTTPS or localhost.
8. Test a new student account with a unique 12-digit LRN, then sign out and sign in again.

SUPER ADMIN ACCOUNT
1. In Supabase Authentication → Users, create the Super Admin login email and password.
2. Copy the Auth User UID.
3. In SQL Editor run:
   insert into public.admin_users (user_id) values ('PASTE-SUPER-ADMIN-USER-UUID');
4. Open admin.html and sign in using that account. Only users listed in public.admin_users can access the Super Admin Dashboard.

12 CLUB OFFICER ACCOUNTS
1. In Supabase Authentication → Users, create a separate login user for each officer who needs access. Use the officer's real email and a secure password. Do not reuse one shared password for all clubs.
2. Copy the new Auth User UID.
3. Sign in to admin.html as Super Admin.
4. Open Officer Accounts. Enter the Auth User UID, officer name, club, and position, then save.
5. Repeat for every officer who should be allowed to reply to that club's chat. Any active officer assigned to a club can read and reply to that club's messages.
6. Deactivate or reactivate an officer from the same tab. Deactivation blocks portal access but does not delete the Supabase Auth user.

STUDENT SIGN-UP
- Students use register.html. They select one club during registration.
- The account is active immediately when Supabase email confirmation is disabled.
- Students must sign in at login.html after registration.
- A duplicate LRN is rejected by the database unique constraint.

OFFLINE
- Load the site online at least once so the browser can cache the shell and files.
- Install the site as an app from the browser if desired.
- Cached pages and club FAQs may be available offline. Authentication, chat, database updates, and announcements require internet.

FILES ADDED
- register.html
- login.html
- reset-password.html
- dashboard.html
- css/portal-auth.css
- js/auth.js
- js/club-faqs.js
- manifest.webmanifest
- sw.js
- supabase/migration_student_portal_auth.sql
