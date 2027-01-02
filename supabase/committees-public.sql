-- Public read access to the committee line-up so the website can show or hide
-- committees live from the admin portal (committees.is_active).
-- Run once in the Supabase SQL editor (or with the pg tool).

alter table public.committees enable row level security;

drop policy if exists "committees: public read" on public.committees;
create policy "committees: public read" on public.committees
for select to anon, authenticated using (true);

drop policy if exists "committees: super admin write" on public.committees;
create policy "committees: super admin write" on public.committees
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

grant select on public.committees to anon;
grant select, insert, update, delete on public.committees to authenticated;
