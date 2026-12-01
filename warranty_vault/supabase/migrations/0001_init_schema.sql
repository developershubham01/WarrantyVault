-- ============================================================================
-- WarrantyVault · Migration 0001 — core schema (docs/06)
-- Apply with: supabase db push   (or paste into SQL editor in order)
-- ============================================================================

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- updated_at trigger helper
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- profiles
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  avatar_path text,
  preferred_currency text not null default 'INR',
  date_format text not null default 'dd MMM yyyy',
  notification_prefs jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists profiles_updated_at on public.profiles;
create trigger profiles_updated_at before update on public.profiles
for each row execute function public.set_updated_at();

-- Auto-create a profile for every new auth user (docs/06 + docs/02.A).
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, split_part(coalesce(new.email, 'there'), '@', 1))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- products
-- ---------------------------------------------------------------------------
create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  category text,
  brand text,
  model_number text,
  serial_number text,
  purchase_date date,
  purchase_price numeric(12,2),
  currency text default 'INR',
  seller_name text,
  warranty_start_date date,
  warranty_end_date date,
  warranty_type text,
  warranty_provider text,
  notes text,
  image_path text,
  is_archived boolean not null default false,
  dates_confirmed boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists products_updated_at on public.products;
create trigger products_updated_at before update on public.products
for each row execute function public.set_updated_at();

create index if not exists products_user_archived_updated_idx
  on public.products (user_id, is_archived, updated_at desc);
create index if not exists products_user_warranty_end_idx
  on public.products (user_id, warranty_end_date);

-- ---------------------------------------------------------------------------
-- documents
-- ---------------------------------------------------------------------------
create table if not exists public.documents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  document_type text not null,
  original_file_name text not null,
  storage_path text not null,
  mime_type text not null,
  file_size_bytes bigint,
  captured_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists documents_updated_at on public.documents;
create trigger documents_updated_at before update on public.documents
for each row execute function public.set_updated_at();

create index if not exists documents_user_product_created_idx
  on public.documents (user_id, product_id, created_at desc);

-- ---------------------------------------------------------------------------
-- reminder_preferences
-- ---------------------------------------------------------------------------
create table if not exists public.reminder_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  days_before integer not null check (days_before >= 0),
  local_time time not null default '09:00',
  enabled boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (product_id, days_before)
);

drop trigger if exists reminder_preferences_updated_at on public.reminder_preferences;
create trigger reminder_preferences_updated_at before update on public.reminder_preferences
for each row execute function public.set_updated_at();

create index if not exists reminder_preferences_product_enabled_idx
  on public.reminder_preferences (product_id, enabled);

-- ---------------------------------------------------------------------------
-- device_tokens (FCM)
-- ---------------------------------------------------------------------------
create table if not exists public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  fcm_token text not null unique,
  platform text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists device_tokens_updated_at on public.device_tokens;
create trigger device_tokens_updated_at before update on public.device_tokens
for each row execute function public.set_updated_at();

create index if not exists device_tokens_user_idx on public.device_tokens (user_id);

-- ---------------------------------------------------------------------------
-- service_events
-- ---------------------------------------------------------------------------
create table if not exists public.service_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  service_date date,
  service_center text,
  issue_description text,
  reference_number text,
  status text,
  cost numeric(12,2),
  currency text default 'INR',
  notes text,
  document_id uuid references public.documents(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists service_events_updated_at on public.service_events;
create trigger service_events_updated_at before update on public.service_events
for each row execute function public.set_updated_at();

create index if not exists service_events_user_product_date_idx
  on public.service_events (user_id, product_id, service_date desc);

-- ---------------------------------------------------------------------------
-- notification_jobs (server-side reminder queue, docs/07)
-- ---------------------------------------------------------------------------
create table if not exists public.notification_jobs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  reminder_date date not null,
  scheduled_for timestamptz not null,
  status text not null default 'pending',
  dedupe_key text not null unique,
  sent_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists notification_jobs_status_scheduled_idx
  on public.notification_jobs (status, scheduled_for);

-- ---------------------------------------------------------------------------
-- subscriptions (server-written entitlement snapshot, docs/10)
-- ---------------------------------------------------------------------------
create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  provider text not null,
  provider_customer_id text,
  provider_subscription_id text,
  plan_id text,
  status text,
  current_period_end timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists subscriptions_updated_at on public.subscriptions;
create trigger subscriptions_updated_at before update on public.subscriptions
for each row execute function public.set_updated_at();

create index if not exists subscriptions_user_idx on public.subscriptions (user_id);
