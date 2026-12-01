# 06 — Database and Supabase

## Data model
Use Supabase Auth for identity and PostgreSQL for relational data. Every user-owned row must be scoped by `user_id` and protected with Row Level Security (RLS).

### Core tables

#### `profiles`
- `id uuid primary key references auth.users(id) on delete cascade`
- `display_name text`
- `avatar_path text`
- `preferred_currency text default 'INR'`
- `date_format text default 'dd MMM yyyy'`
- `created_at timestamptz`
- `updated_at timestamptz`

#### `products`
- `id uuid primary key`
- `user_id uuid not null references auth.users(id) on delete cascade`
- `name text not null`
- `category text`
- `brand text`
- `model_number text`
- `serial_number text`
- `purchase_date date`
- `purchase_price numeric(12,2)`
- `currency text default 'INR'`
- `seller_name text`
- `warranty_start_date date`
- `warranty_end_date date`
- `warranty_type text`
- `warranty_provider text`
- `notes text`
- `image_path text`
- `is_archived boolean default false`
- `created_at timestamptz default now()`
- `updated_at timestamptz default now()`

#### `documents`
- `id uuid primary key`
- `user_id uuid not null references auth.users(id) on delete cascade`
- `product_id uuid references products(id) on delete set null`
- `document_type text not null`
- `original_file_name text not null`
- `storage_path text not null`
- `mime_type text not null`
- `file_size_bytes bigint`
- `captured_at timestamptz`
- `created_at timestamptz default now()`

#### `reminder_preferences`
- `id uuid primary key`
- `user_id uuid not null references auth.users(id) on delete cascade`
- `product_id uuid not null references products(id) on delete cascade`
- `days_before integer not null`
- `local_time time not null default '09:00'`
- `enabled boolean default true`
- `created_at timestamptz default now()`
- Unique constraint on `(product_id, days_before)`

#### `device_tokens`
- `id uuid primary key`
- `user_id uuid not null references auth.users(id) on delete cascade`
- `fcm_token text not null`
- `platform text`
- `updated_at timestamptz default now()`
- Unique constraint on `fcm_token`

#### `service_events`
- `id uuid primary key`
- `user_id uuid not null references auth.users(id) on delete cascade`
- `product_id uuid not null references products(id) on delete cascade`
- `service_date date`
- `service_center text`
- `issue_description text`
- `reference_number text`
- `status text`
- `cost numeric(12,2)`
- `currency text default 'INR'`
- `notes text`
- `created_at timestamptz default now()`

#### `notification_jobs`
- `id uuid primary key`
- `user_id uuid not null references auth.users(id) on delete cascade`
- `product_id uuid not null references products(id) on delete cascade`
- `reminder_date date not null`
- `scheduled_for timestamptz not null`
- `status text not null default 'pending'`
- `dedupe_key text not null unique`
- `sent_at timestamptz`
- `created_at timestamptz default now()`

#### `subscriptions`
Store a minimal entitlement snapshot, not card data:
- `id uuid primary key`
- `user_id uuid not null references auth.users(id) on delete cascade`
- `provider text not null`
- `provider_customer_id text`
- `provider_subscription_id text`
- `plan_id text`
- `status text`
- `current_period_end timestamptz`
- `updated_at timestamptz`

## Important indexes
- `products(user_id, is_archived, updated_at desc)`
- `products(user_id, warranty_end_date)`
- `documents(user_id, product_id, created_at desc)`
- `service_events(user_id, product_id, service_date desc)`
- `notification_jobs(status, scheduled_for)`
- `reminder_preferences(product_id, enabled)`

## Storage buckets
Create private buckets:
- `product-documents`
- `product-images`
- `avatars`

Storage path convention:
`{user_id}/{product_id}/{document_id}/{safe_filename}`

Never use public buckets for invoices or warranty documents. Use short-lived signed URLs after server-side ownership checks.

## RLS requirements
Enable RLS on every user-owned table.

Example policy pattern for products:
```sql
alter table public.products enable row level security;

create policy "Users can read own products"
on public.products for select
using (auth.uid() = user_id);

create policy "Users can insert own products"
on public.products for insert
with check (auth.uid() = user_id);

create policy "Users can update own products"
on public.products for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

create policy "Users can delete own products"
on public.products for delete
using (auth.uid() = user_id);
```

Repeat equivalent ownership policies for all user-owned tables. For child records, ensure both `user_id = auth.uid()` and the referenced parent belongs to that user. Do not rely only on client-side filtering.

## Server-side functions
Use Edge Functions or a trusted backend for:
- FCM push dispatch.
- Subscription receipt verification/webhooks.
- Scheduled reminder processing.
- Account deletion orchestration.
- Signed URL issuance if additional authorization checks are needed.

Never put Supabase service-role keys, FCM server credentials, payment secrets, or webhook secrets in Flutter code.

## Date and status logic
- Store warranty dates as PostgreSQL `date` when they represent calendar dates.
- Store actual event timestamps as `timestamptz`.
- Treat the user's configured local reminder time and timezone explicitly.
- Keep status calculation consistent in client and server logic; server is authoritative for scheduled jobs.
- Add tests for leap years, month boundaries, timezone/DST transitions, and missing dates.
