-- VEERORA MUN: visitor messages from the website contact form (FAQ page).
-- Run this once in the Supabase SQL editor for project qzzsrehkgzusicswbysh.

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

alter table public.contact_messages enable row level security;

-- Visitors (anonymous) may only add a new message. They cannot read or change messages.
grant insert (name, email, topic, message) on public.contact_messages to anon, authenticated;
grant select, update on public.contact_messages to authenticated;

drop policy if exists "visitors can send contact messages" on public.contact_messages;
create policy "visitors can send contact messages"
on public.contact_messages
for insert to anon, authenticated
with check (
  status = 'new'
  and char_length(name) between 1 and 120
  and char_length(email) between 3 and 254
  and char_length(message) between 5 and 4000
);

-- Active staff can read messages in the portal.
drop policy if exists "active staff read contact messages" on public.contact_messages;
create policy "active staff read contact messages"
on public.contact_messages
for select to authenticated
using (
  exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and p.status = 'active'
      and p.role in ('super_admin', 'secretariat', 'live_operator')
  )
);

-- Only a super admin can change the status of a message.
drop policy if exists "super admins update contact messages" on public.contact_messages;
create policy "super admins update contact messages"
on public.contact_messages
for update to authenticated
using (
  exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and p.status = 'active'
      and p.role = 'super_admin'
  )
)
with check (
  exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and p.status = 'active'
      and p.role = 'super_admin'
  )
);
