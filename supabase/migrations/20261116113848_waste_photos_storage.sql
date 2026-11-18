begin;

-- Public image URLs are used by reports. Object metadata and uploads remain
-- scoped to the verified Clerk subject; retries never overwrite an object.
insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('waste-photos', 'waste-photos', true, 307200, array['image/jpeg'])
on conflict(id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists waste_photos_insert_own on storage.objects;
create policy waste_photos_insert_own on storage.objects for insert
to authenticated with check (
  bucket_id = 'waste-photos'
  and (storage.foldername(name))[1] = (select auth.jwt()->>'sub')
);

drop policy if exists waste_photos_select_own on storage.objects;
create policy waste_photos_select_own on storage.objects for select
to authenticated using (
  bucket_id = 'waste-photos'
  and (storage.foldername(name))[1] = (select auth.jwt()->>'sub')
);

-- No client UPDATE/DELETE policy: uploaded evidence cannot be replaced.
commit;
