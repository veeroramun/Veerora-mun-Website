-- VEERORA MUN: posts and updates (admin portal -> home page -> read more page).
-- Run once in the Supabase SQL editor of the VEERORA project.

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  section text not null default 'Updates' check (char_length(section) between 1 and 60),
  thumbnail_text text not null check (char_length(thumbnail_text) between 1 and 200),
  title text,
  body text not null default '',
  thumbnail_path text,
  status text not null default 'draft' check (status in ('draft', 'published')),
  published_at timestamptz,
  created_by uuid references public.profiles(id),
  updated_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.post_media (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  kind text not null check (kind in ('image', 'video')),
  url text not null,
  caption text,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists post_media_post_id_idx on public.post_media(post_id);

alter table public.posts enable row level security;
alter table public.post_media enable row level security;

-- Anyone can read published posts and their media.
drop policy if exists "posts: public read published" on public.posts;
create policy "posts: public read published" on public.posts
for select to anon, authenticated using (status = 'published');

drop policy if exists "posts: active staff read" on public.posts;
create policy "posts: active staff read" on public.posts
for select to authenticated using (public.is_active_staff());

drop policy if exists "posts: super admin write" on public.posts;
create policy "posts: super admin write" on public.posts
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

drop policy if exists "post_media: public read published" on public.post_media;
create policy "post_media: public read published" on public.post_media
for select to anon, authenticated using (
  exists (select 1 from public.posts p where p.id = post_id and p.status = 'published')
);

drop policy if exists "post_media: active staff read" on public.post_media;
create policy "post_media: active staff read" on public.post_media
for select to authenticated using (public.is_active_staff());

drop policy if exists "post_media: super admin write" on public.post_media;
create policy "post_media: super admin write" on public.post_media
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

grant select on public.posts, public.post_media to anon;
grant select, insert, update, delete on public.posts, public.post_media to authenticated;

-- Public storage bucket for thumbnails and post photos/videos.
insert into storage.buckets (id, name, public, file_size_limit)
values ('veerora-posts', 'veerora-posts', true, 104857600)
on conflict (id) do update set public = true, file_size_limit = excluded.file_size_limit;

drop policy if exists "veerora posts public read" on storage.objects;
create policy "veerora posts public read" on storage.objects
for select to anon, authenticated using (bucket_id = 'veerora-posts');

drop policy if exists "veerora posts admin write" on storage.objects;
create policy "veerora posts admin write" on storage.objects
for insert to authenticated with check (bucket_id = 'veerora-posts' and public.is_super_admin());

drop policy if exists "veerora posts admin update" on storage.objects;
create policy "veerora posts admin update" on storage.objects
for update to authenticated using (bucket_id = 'veerora-posts' and public.is_super_admin());

drop policy if exists "veerora posts admin delete" on storage.objects;
create policy "veerora posts admin delete" on storage.objects
for delete to authenticated using (bucket_id = 'veerora-posts' and public.is_super_admin());
