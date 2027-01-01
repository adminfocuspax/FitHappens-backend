-- Storage: the private media bucket. The bucket row is DML (insert into
-- storage.buckets), so it lives only in the versioned baseline migration,
-- never here. The RLS policy on storage.objects IS tracked schema and lives
-- here. Object paths are <user_id>/<uuid>.<ext>; the frontend stores file
-- names only and resolves them client-side.

create policy media_owner_all on storage.objects for all using (
  bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text
) with check (
  bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text
);
