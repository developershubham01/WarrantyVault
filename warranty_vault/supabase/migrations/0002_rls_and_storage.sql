-- ============================================================================
-- WarrantyVault · Migration 0002 — Row Level Security (docs/06, docs/09)
-- Every user-owned table gets full ownership policies. The subscriptions
-- table is READ-ONLY for users: entitlements are server-authoritative.
-- ============================================================================

alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.documents enable row level security;
alter table public.reminder_preferences enable row level security;
alter table public.device_tokens enable row level security;
alter table public.service_events enable row level security;
alter table public.notification_jobs enable row level security;
alter table public.subscriptions enable row level security;

-- profiles -------------------------------------------------------------------
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
for select using (auth.uid() = id);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
for insert with check (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
for update using (auth.uid() = id) with check (auth.uid() = id);

-- No delete policy: account deletion goes through the server-side RPC.

-- products -------------------------------------------------------------------
drop policy if exists "products_select_own" on public.products;
create policy "products_select_own" on public.products
for select using (auth.uid() = user_id);

drop policy if exists "products_insert_own" on public.products;
create policy "products_insert_own" on public.products
for insert with check (auth.uid() = user_id);

drop policy if exists "products_update_own" on public.products;
create policy "products_update_own" on public.products
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "products_delete_own" on public.products;
create policy "products_delete_own" on public.products
for delete using (auth.uid() = user_id);

-- documents -------------------------------------------------------------------
drop policy if exists "documents_select_own" on public.documents;
create policy "documents_select_own" on public.documents
for select using (auth.uid() = user_id);

drop policy if exists "documents_insert_own" on public.documents;
create policy "documents_insert_own" on public.documents
for insert with check (auth.uid() = user_id);

drop policy if exists "documents_update_own" on public.documents;
create policy "documents_update_own" on public.documents
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "documents_delete_own" on public.documents;
create policy "documents_delete_own" on public.documents
for delete using (auth.uid() = user_id);

-- reminder_preferences ---------------------------------------------------------
drop policy if exists "reminder_prefs_select_own" on public.reminder_preferences;
create policy "reminder_prefs_select_own" on public.reminder_preferences
for select using (auth.uid() = user_id);

drop policy if exists "reminder_prefs_insert_own" on public.reminder_preferences;
create policy "reminder_prefs_insert_own" on public.reminder_preferences
for insert with check (
  auth.uid() = user_id
  and exists (
    select 1 from public.products p
    where p.id = product_id and p.user_id = auth.uid()
  )
);

drop policy if exists "reminder_prefs_update_own" on public.reminder_preferences;
create policy "reminder_prefs_update_own" on public.reminder_preferences
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "reminder_prefs_delete_own" on public.reminder_preferences;
create policy "reminder_prefs_delete_own" on public.reminder_preferences
for delete using (auth.uid() = user_id);

-- device_tokens ----------------------------------------------------------------
drop policy if exists "device_tokens_select_own" on public.device_tokens;
create policy "device_tokens_select_own" on public.device_tokens
for select using (auth.uid() = user_id);

drop policy if exists "device_tokens_insert_own" on public.device_tokens;
create policy "device_tokens_insert_own" on public.device_tokens
for insert with check (auth.uid() = user_id);

drop policy if exists "device_tokens_delete_own" on public.device_tokens;
create policy "device_tokens_delete_own" on public.device_tokens
for delete using (auth.uid() = user_id);

-- service_events ---------------------------------------------------------------
drop policy if exists "service_events_select_own" on public.service_events;
create policy "service_events_select_own" on public.service_events
for select using (auth.uid() = user_id);

drop policy if exists "service_events_insert_own" on public.service_events;
create policy "service_events_insert_own" on public.service_events
for insert with check (
  auth.uid() = user_id
  and exists (
    select 1 from public.products p
    where p.id = product_id and p.user_id = auth.uid()
  )
);

drop policy if exists "service_events_update_own" on public.service_events;
create policy "service_events_update_own" on public.service_events
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "service_events_delete_own" on public.service_events;
create policy "service_events_delete_own" on public.service_events
for delete using (auth.uid() = user_id);

-- notification_jobs: users may READ their jobs (reminder center transparency)
-- but never write them — the scheduler Edge Function owns writes.
drop policy if exists "notification_jobs_select_own" on public.notification_jobs;
create policy "notification_jobs_select_own" on public.notification_jobs
for select using (auth.uid() = user_id);

-- subscriptions: READ-ONLY for users (docs/10 — never trust a client flag).
drop policy if exists "subscriptions_select_own" on public.subscriptions;
create policy "subscriptions_select_own" on public.subscriptions
for select using (auth.uid() = user_id);

-- ============================================================================
-- Account deletion RPC (docs/09 flow, step 4): deletes all user-owned rows.
-- SECURITY DEFINER so storage object cleanup can be orchestrated inside.
-- ============================================================================
create or replace function public.delete_user_data()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target_user uuid := auth.uid();
begin
  if target_user is null then
    raise exception 'Not authenticated';
  end if;

  -- Children first (FK cascades would also handle these, but be explicit).
  delete from public.notification_jobs where user_id = target_user;
  delete from public.reminder_preferences where user_id = target_user;
  delete from public.service_events where user_id = target_user;
  delete from public.documents where user_id = target_user;
  delete from public.products where user_id = target_user;
  delete from public.device_tokens where user_id = target_user;
  delete from public.subscriptions where user_id = target_user;
  delete from public.profiles where id = target_user;

  -- auth.users deletion itself requires the service role (Edge Function
  -- `delete-account` calls auth.admin.deleteUser with the service key).
end;
$$;

-- ============================================================================
-- Storage: private buckets + ownership-scoped policies (docs/06).
-- ============================================================================
insert into storage.buckets (id, name, public)
values ('product-documents', 'product-documents', false)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', false)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', false)
on conflict (id) do nothing;

-- Path convention: {user_id}/{product_id}/{document_id}/{safe_filename}
-- => first path segment must equal the caller's uid.

drop policy if exists "documents_bucket_read_own" on storage.objects;
create policy "documents_bucket_read_own" on storage.objects
for select to authenticated
using (
  bucket_id = 'product-documents'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "documents_bucket_insert_own" on storage.objects;
create policy "documents_bucket_insert_own" on storage.objects
for insert to authenticated
with check (
  bucket_id = 'product-documents'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "documents_bucket_delete_own" on storage.objects;
create policy "documents_bucket_delete_own" on storage.objects
for delete to authenticated
using (
  bucket_id = 'product-documents'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- product-images (optional product photos), same ownership rule.
drop policy if exists "images_bucket_read_own" on storage.objects;
create policy "images_bucket_read_own" on storage.objects
for select to authenticated
using (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "images_bucket_insert_own" on storage.objects;
create policy "images_bucket_insert_own" on storage.objects
for insert to authenticated
with check (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "images_bucket_delete_own" on storage.objects;
create policy "images_bucket_delete_own" on storage.objects
for delete to authenticated
using (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- avatars: users own their own avatar file(s).
drop policy if exists "avatars_bucket_all_own" on storage.objects;
create policy "avatars_bucket_all_own" on storage.objects
for all to authenticated
using (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);
