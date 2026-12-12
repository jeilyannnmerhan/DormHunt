-- DormHunt: photo storage for dorm listings.
-- Run this ONCE in the Supabase SQL Editor (safe to re-run).
-- It creates a public "dorm-photos" bucket. Anyone can view a photo by its
-- link, but only a signed-in owner can upload, replace or delete files in
-- their own folder (<their user id>/...).

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'dorm-photos',
  'dorm-photos',
  true,
  5242880, -- 5 MB
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "dorm photos owner select" on storage.objects;
create policy "dorm photos owner select" on storage.objects
  for select to authenticated
  using (bucket_id = 'dorm-photos'
         and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "dorm photos owner insert" on storage.objects;
create policy "dorm photos owner insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'dorm-photos'
              and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "dorm photos owner update" on storage.objects;
create policy "dorm photos owner update" on storage.objects
  for update to authenticated
  using (bucket_id = 'dorm-photos'
         and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "dorm photos owner delete" on storage.objects;
create policy "dorm photos owner delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'dorm-photos'
         and (storage.foldername(name))[1] = auth.uid()::text);
