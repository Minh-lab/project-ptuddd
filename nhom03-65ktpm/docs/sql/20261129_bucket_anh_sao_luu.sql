begin;

insert into storage.buckets (id, name, public)
values ('note-images', 'note-images', false)
on conflict (id) do nothing;

do $$
begin
  if exists (
    select 1 from storage.buckets where id = 'note-images' and public
  ) then
    raise exception 'The note-images bucket must be private';
  end if;
end;
$$;

drop policy if exists smartnote_note_images_read on storage.objects;
create policy smartnote_note_images_read
  on storage.objects for select to authenticated
  using (
    bucket_id = 'note-images'
    and (storage.foldername(name))[1] = (select auth.uid()::text)
  );

drop policy if exists smartnote_note_images_insert on storage.objects;
create policy smartnote_note_images_insert
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'note-images'
    and (storage.foldername(name))[1] = (select auth.uid()::text)
  );

drop policy if exists smartnote_note_images_delete on storage.objects;
create policy smartnote_note_images_delete
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'note-images'
    and (storage.foldername(name))[1] = (select auth.uid()::text)
  );

commit;
