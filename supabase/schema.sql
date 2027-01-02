-- VEERORA MUN 2027 — full Supabase schema for the public site and the portal.
-- Run once in the Supabase SQL editor of the new project, then seed an admin profile.

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  display_name text not null,
  username text,
  role text not null default 'secretariat' check (role in ('super_admin', 'secretariat', 'live_operator')),
  status text not null default 'active' check (status in ('active', 'suspended', 'pending')),
  committee_code text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.committees (
  code text primary key,
  name text not null,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  audience text not null default 'secretariat' check (audience in ('secretariat', 'all_members')),
  status text not null default 'draft' check (status in ('draft', 'published')),
  publish_at timestamptz not null default now(),
  created_by uuid references public.profiles(id),
  updated_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_user_id uuid references public.profiles(id),
  action text not null,
  target_type text,
  target_id text,
  details_json jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.cms_pages (
  slug text primary key,
  title text not null,
  content_json jsonb not null default '{}'::jsonb,
  status text not null default 'draft' check (status in ('draft', 'published')),
  updated_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.cms_revisions (
  id uuid primary key default gen_random_uuid(),
  page_slug text not null,
  title text not null,
  content_json jsonb not null default '{}'::jsonb,
  changed_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.livestream_feeds (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  platform text not null default 'youtube' check (platform in ('youtube', 'instagram')),
  operator_user_id uuid references public.profiles(id),
  status text not null default 'planned' check (status in ('planned', 'ready', 'live', 'ended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.meeting_events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  starts_at timestamptz not null,
  location text,
  committee_code text,
  notes text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.meeting_rooms (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  status text not null default 'available',
  created_at timestamptz not null default now()
);

create table if not exists public.meeting_assignments (
  id uuid primary key default gen_random_uuid(),
  meeting_event_id uuid references public.meeting_events(id) on delete cascade,
  room_id uuid references public.meeting_rooms(id) on delete set null,
  user_id uuid references public.profiles(id) on delete set null,
  role text,
  created_at timestamptz not null default now()
);

create table if not exists public.resources (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text not null,
  visibility text not null default 'delegates' check (visibility in ('delegates', 'secretariat', 'all_members')),
  description text,
  storage_key text not null,
  uploaded_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.secretariat_applications (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  email text not null,
  phone text not null,
  institution text not null,
  academic_level text not null,
  preferred_department text not null,
  experience text not null,
  affiliations text not null,
  discovery_source text not null,
  cv_storage_key text,
  status text not null default 'pending' check (status in ('pending', 'under_review', 'shortlisted', 'accepted', 'rejected')),
  reviewed_by uuid references public.profiles(id),
  submitted_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.secretariat_interviews (
  id uuid primary key default gen_random_uuid(),
  application_id uuid not null references public.secretariat_applications(id) on delete cascade,
  interviewer_id uuid references public.profiles(id),
  scheduled_at timestamptz not null,
  duration_minutes integer not null default 20 check (duration_minutes between 10 and 180),
  mode text not null default 'online' check (mode in ('online', 'in_person')),
  location text,
  notes text,
  status text not null default 'scheduled' check (status in ('scheduled', 'confirmed', 'completed', 'no_show', 'cancelled')),
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.suggestions (
  id uuid primary key default gen_random_uuid(),
  subject text not null,
  message text not null,
  status text not null default 'new' check (status in ('new', 'under_review', 'accepted', 'declined', 'implemented')),
  response text,
  submitted_by uuid not null default auth.uid() references public.profiles(id),
  reviewed_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  assigned_to uuid references public.profiles(id),
  created_by uuid references public.profiles(id),
  due_at timestamptz,
  status text not null default 'assigned' check (status in ('assigned', 'in_progress', 'completed', 'reviewed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.task_reports (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  submitted_by uuid references public.profiles(id),
  report_text text not null,
  status text not null default 'submitted' check (status in ('submitted', 'reviewed', 'changes_requested')),
  reviewed_by uuid references public.profiles(id),
  review_note text,
  reviewed_at timestamptz,
  submitted_at timestamptz not null default now()
);

create table if not exists public.contact_messages (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 120),
  email text not null check (char_length(email) between 3 and 254),
  topic text not null default 'General enquiry',
  message text not null check (char_length(message) between 5 and 4000),
  status text not null default 'new' check (status in ('new', 'read', 'replied', 'archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Helpers (security definer so policies can read profiles without recursion)
-- ---------------------------------------------------------------------------
create or replace function public.is_active_staff()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and status = 'active' and role in ('super_admin', 'secretariat', 'live_operator')
  );
$$;

create or replace function public.is_super_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and status = 'active' and role = 'super_admin'
  );
$$;

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.committees enable row level security;
alter table public.announcements enable row level security;
alter table public.audit_logs enable row level security;
alter table public.cms_pages enable row level security;
alter table public.cms_revisions enable row level security;
alter table public.livestream_feeds enable row level security;
alter table public.meeting_events enable row level security;
alter table public.meeting_rooms enable row level security;
alter table public.meeting_assignments enable row level security;
alter table public.resources enable row level security;
alter table public.secretariat_applications enable row level security;
alter table public.secretariat_interviews enable row level security;
alter table public.suggestions enable row level security;
alter table public.tasks enable row level security;
alter table public.task_reports enable row level security;
alter table public.contact_messages enable row level security;

-- profiles
drop policy if exists "profiles: own or active staff read" on public.profiles;
create policy "profiles: own or active staff read" on public.profiles
for select to authenticated using (id = auth.uid() or public.is_active_staff());
drop policy if exists "profiles: super admin update" on public.profiles;
create policy "profiles: super admin update" on public.profiles
for update to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- committees
drop policy if exists "committees: public read" on public.committees;
create policy "committees: public read" on public.committees
for select to anon, authenticated using (true);

drop policy if exists "committees: active staff read" on public.committees;
create policy "committees: active staff read" on public.committees
for select to authenticated using (public.is_active_staff());

-- announcements
drop policy if exists "announcements: active staff read" on public.announcements;
create policy "announcements: active staff read" on public.announcements
for select to authenticated using (public.is_active_staff());
drop policy if exists "announcements: super admin write" on public.announcements;
create policy "announcements: super admin write" on public.announcements
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- audit_logs
drop policy if exists "audit_logs: super admin read" on public.audit_logs;
create policy "audit_logs: super admin read" on public.audit_logs
for select to authenticated using (public.is_super_admin());
drop policy if exists "audit_logs: super admin insert" on public.audit_logs;
create policy "audit_logs: super admin insert" on public.audit_logs
for insert to authenticated with check (public.is_super_admin());

-- cms_pages (public can read the published site text only; staff can manage)
drop policy if exists "cms_pages: public read published site content" on public.cms_pages;
create policy "cms_pages: public read published site content" on public.cms_pages
for select to anon, authenticated using (slug = 'site-content-published' and status = 'published');
drop policy if exists "cms_pages: active staff read" on public.cms_pages;
create policy "cms_pages: active staff read" on public.cms_pages
for select to authenticated using (public.is_active_staff());
drop policy if exists "cms_pages: super admin write" on public.cms_pages;
create policy "cms_pages: super admin write" on public.cms_pages
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- cms_revisions
drop policy if exists "cms_revisions: super admin read" on public.cms_revisions;
create policy "cms_revisions: super admin read" on public.cms_revisions
for select to authenticated using (public.is_super_admin());
drop policy if exists "cms_revisions: super admin insert" on public.cms_revisions;
create policy "cms_revisions: super admin insert" on public.cms_revisions
for insert to authenticated with check (public.is_super_admin());

-- livestream_feeds
drop policy if exists "livestream_feeds: admin or assigned operator read" on public.livestream_feeds;
create policy "livestream_feeds: admin or assigned operator read" on public.livestream_feeds
for select to authenticated using (public.is_super_admin() or operator_user_id = auth.uid());
drop policy if exists "livestream_feeds: super admin write" on public.livestream_feeds;
create policy "livestream_feeds: super admin write" on public.livestream_feeds
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- meeting_events / meeting_rooms / meeting_assignments
drop policy if exists "meeting_events: active staff read" on public.meeting_events;
create policy "meeting_events: active staff read" on public.meeting_events
for select to authenticated using (public.is_active_staff());
drop policy if exists "meeting_events: super admin write" on public.meeting_events;
create policy "meeting_events: super admin write" on public.meeting_events
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

drop policy if exists "meeting_rooms: active staff read" on public.meeting_rooms;
create policy "meeting_rooms: active staff read" on public.meeting_rooms
for select to authenticated using (public.is_active_staff());
drop policy if exists "meeting_rooms: super admin write" on public.meeting_rooms;
create policy "meeting_rooms: super admin write" on public.meeting_rooms
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

drop policy if exists "meeting_assignments: active staff read" on public.meeting_assignments;
create policy "meeting_assignments: active staff read" on public.meeting_assignments
for select to authenticated using (public.is_active_staff());
drop policy if exists "meeting_assignments: super admin write" on public.meeting_assignments;
create policy "meeting_assignments: super admin write" on public.meeting_assignments
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- resources (admin only; no delegate portal exists yet)
drop policy if exists "resources: super admin all" on public.resources;
create policy "resources: super admin all" on public.resources
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- secretariat_applications (anyone can apply; only admin can read or change)
drop policy if exists "applications: visitors can apply" on public.secretariat_applications;
create policy "applications: visitors can apply" on public.secretariat_applications
for insert to anon, authenticated with check (status = 'pending' and reviewed_by is null);
drop policy if exists "applications: super admin read" on public.secretariat_applications;
create policy "applications: super admin read" on public.secretariat_applications
for select to authenticated using (public.is_super_admin());
drop policy if exists "applications: super admin update" on public.secretariat_applications;
create policy "applications: super admin update" on public.secretariat_applications
for update to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- secretariat_interviews (admin only)
drop policy if exists "interviews: super admin all" on public.secretariat_interviews;
create policy "interviews: super admin all" on public.secretariat_interviews
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- suggestions (staff send and read their own; admin reads and answers all)
drop policy if exists "suggestions: own or admin read" on public.suggestions;
create policy "suggestions: own or admin read" on public.suggestions
for select to authenticated using (submitted_by = auth.uid() or public.is_super_admin());
drop policy if exists "suggestions: staff insert own" on public.suggestions;
create policy "suggestions: staff insert own" on public.suggestions
for insert to authenticated with check (submitted_by = auth.uid() and public.is_active_staff());
drop policy if exists "suggestions: super admin update" on public.suggestions;
create policy "suggestions: super admin update" on public.suggestions
for update to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- tasks (admin assigns; staff see their own; staff change status through the RPC)
drop policy if exists "tasks: admin or assignee read" on public.tasks;
create policy "tasks: admin or assignee read" on public.tasks
for select to authenticated using (public.is_super_admin() or assigned_to = auth.uid());
drop policy if exists "tasks: super admin write" on public.tasks;
create policy "tasks: super admin write" on public.tasks
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- task_reports
drop policy if exists "task_reports: admin or author read" on public.task_reports;
create policy "task_reports: admin or author read" on public.task_reports
for select to authenticated using (public.is_super_admin() or submitted_by = auth.uid());
drop policy if exists "task_reports: staff insert own" on public.task_reports;
create policy "task_reports: staff insert own" on public.task_reports
for insert to authenticated with check (submitted_by = auth.uid() and public.is_active_staff());
drop policy if exists "task_reports: super admin update" on public.task_reports;
create policy "task_reports: super admin update" on public.task_reports
for update to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- contact_messages (visitors send; active staff read; admin sets status)
drop policy if exists "visitors can send contact messages" on public.contact_messages;
create policy "visitors can send contact messages" on public.contact_messages
for insert to anon, authenticated with check (
  status = 'new'
  and char_length(name) between 1 and 120
  and char_length(email) between 3 and 254
  and char_length(message) between 5 and 4000
);
drop policy if exists "active staff read contact messages" on public.contact_messages;
create policy "active staff read contact messages" on public.contact_messages
for select to authenticated using (public.is_active_staff());
drop policy if exists "super admins update contact messages" on public.contact_messages;
create policy "super admins update contact messages" on public.contact_messages
for update to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

-- ---------------------------------------------------------------------------
-- RPC: staff move their own task forward
-- ---------------------------------------------------------------------------
create or replace function public.update_my_task_status(task_id uuid, new_status text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if new_status not in ('assigned', 'in_progress', 'completed', 'reviewed') then
    raise exception 'Invalid task status';
  end if;
  update public.tasks set status = new_status, updated_at = now()
  where id = task_id and assigned_to = auth.uid();
  if not found then
    raise exception 'Task not found for this account';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Grants
-- ---------------------------------------------------------------------------
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant insert (name, email, topic, message) on public.contact_messages to anon;
grant insert (full_name, email, phone, institution, academic_level, preferred_department, experience, affiliations, discovery_source, cv_storage_key)
  on public.secretariat_applications to anon;
grant select on public.cms_pages to anon;
grant select on public.committees to anon;

revoke execute on function public.is_active_staff() from anon, public;
revoke execute on function public.is_super_admin() from anon, public;
revoke execute on function public.update_my_task_status(uuid, text) from anon, public;
grant execute on function public.is_active_staff() to authenticated;
grant execute on function public.is_super_admin() to authenticated;
grant execute on function public.update_my_task_status(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Storage buckets (private) and their policies
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit)
values ('secretariat-cvs', 'secretariat-cvs', false, 10485760),
       ('veerora-resources', 'veerora-resources', false, 52428800)
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit;

drop policy if exists "veerora cvs upload" on storage.objects;
create policy "veerora cvs upload" on storage.objects
for insert to anon, authenticated with check (bucket_id = 'secretariat-cvs');

drop policy if exists "veerora cvs staff read" on storage.objects;
create policy "veerora cvs staff read" on storage.objects
for select to authenticated using (bucket_id = 'secretariat-cvs' and public.is_active_staff());

drop policy if exists "veerora resources admin write" on storage.objects;
create policy "veerora resources admin write" on storage.objects
for insert to authenticated with check (bucket_id = 'veerora-resources' and public.is_super_admin());

drop policy if exists "veerora resources admin read" on storage.objects;
create policy "veerora resources admin read" on storage.objects
for select to authenticated using (bucket_id = 'veerora-resources' and public.is_super_admin());

-- ---------------------------------------------------------------------------
-- Seed: the seven fixed VEERORA 2027 committees
-- ---------------------------------------------------------------------------
insert into public.committees (code, name, description, is_active) values
  ('WW3', 'World War III', 'The Global War of Chaos — crisis simulation.', true),
  ('PARL', 'Deadlock Session of the Rajya Sabha & Lok Sabha', 'The Parliament in Stalemate.', true),
  ('OLY', 'The Fate of Olympus', 'The Heavens at the Brink of War — double-cabinet crisis.', false),
  ('ATOM', 'The Interim Committee on Atomic Policy, 1945', 'The Future of War Rests in Your Hands.', true),
  ('SPECPOL', 'United Nations General Assembly: Special Political and Decolonization Committee', 'For the Rights of the Weak.', true),
  ('UNSC', 'United Nations Security Council', 'Swift & Powerful Action.', false),
  ('IPL', 'Indian Premier League Auction', 'Where Legends Are Made.', false)
on conflict (code) do update set name = excluded.name, description = excluded.description, is_active = excluded.is_active;
