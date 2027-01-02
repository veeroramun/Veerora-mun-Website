-- Update the portal committee list to the exact brochure names.
-- Revealed: WW3, PARL, ATOM, SPECPOL. Coming soon: OLY, UNSC, IPL.
insert into public.committees (code, name, description, is_active) values
  ('WW3', 'World War III', 'The Global War of Chaos — crisis simulation.', true),
  ('PARL', 'Deadlock Session of the Rajya Sabha & Lok Sabha', 'The Parliament in Stalemate.', true),
  ('OLY', 'The Fate of Olympus', 'The Heavens at the Brink of War — double-cabinet crisis.', false),
  ('ATOM', 'The Interim Committee on Atomic Policy, 1945', 'The Future of War Rests in Your Hands.', true),
  ('SPECPOL', 'United Nations General Assembly: Special Political and Decolonization Committee', 'For the Rights of the Weak.', true),
  ('UNSC', 'United Nations Security Council', 'Swift & Powerful Action.', false),
  ('IPL', 'Indian Premier League Auction', 'Where Legends Are Made.', false)
on conflict (code) do update set name = excluded.name, description = excluded.description, is_active = excluded.is_active;

-- Public read for the website reveal toggle (admin portal -> committees.is_active)
drop policy if exists "committees: public read" on public.committees;
create policy "committees: public read" on public.committees
for select to anon, authenticated using (true);
drop policy if exists "committees: super admin write" on public.committees;
create policy "committees: super admin write" on public.committees
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());
grant select on public.committees to anon;
