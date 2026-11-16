-- Village Asset Map — Village Asset Mapping & Geo-Spatial Governance
-- Supabase / PostgreSQL schema aligned with the Flutter app models.
-- Tables/columns use the exact names expected by the app and DemoData.

begin;

create extension if not exists pgcrypto;

create table if not exists public.assets (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null,
  condition text not null,
  latitude double precision not null,
  longitude double precision not null,
  ward_number integer not null check (ward_number >= 1),
  population_served integer not null default 0 check (population_served >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.inventory_prices (
  id uuid primary key default gen_random_uuid(),
  material_name text not null,
  category text not null,
  unit_metric text not null,
  unit_cost_inr numeric(12,2) not null check (unit_cost_inr >= 0),
  stock_quantity integer not null default 0
);

create table if not exists public.grievances (
  id uuid primary key default gen_random_uuid(),
  asset_id uuid references public.assets(id) on delete set null,
  citizen_name text not null,
  contact_number text not null default '',
  description text not null,
  photo_url text,
  status text not null default 'Pending',
  urgency_score integer not null default 1 check (urgency_score between 1 and 10),
  created_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  admin_id text not null,
  action_type text not null,
  timestamp timestamptz not null default now()
);

create index if not exists assets_ward_number_idx on public.assets (ward_number);
create index if not exists assets_category_idx on public.assets (category);
create index if not exists grievances_asset_id_idx on public.grievances (asset_id);
create index if not exists grievances_status_idx on public.grievances (status);
create index if not exists grievances_created_at_idx on public.grievances (created_at desc);
create index if not exists audit_logs_timestamp_idx on public.audit_logs (timestamp desc);

-- Row Level Security (permissive demo-friendly policies; tighten for production).
alter table public.assets enable row level security;
alter table public.inventory_prices enable row level security;
alter table public.grievances enable row level security;
alter table public.audit_logs enable row level security;

drop policy if exists "assets_select" on public.assets;
create policy "assets_select" on public.assets for select using (true);
drop policy if exists "assets_insert" on public.assets;
create policy "assets_insert" on public.assets for insert with check (true);
drop policy if exists "assets_update" on public.assets;
create policy "assets_update" on public.assets for update using (true) with check (true);
drop policy if exists "assets_delete" on public.assets;
create policy "assets_delete" on public.assets for delete using (true);

drop policy if exists "inventory_select" on public.inventory_prices;
create policy "inventory_select" on public.inventory_prices for select using (true);
drop policy if exists "inventory_insert" on public.inventory_prices;
create policy "inventory_insert" on public.inventory_prices for insert with check (true);
drop policy if exists "inventory_update" on public.inventory_prices;
create policy "inventory_update" on public.inventory_prices for update using (true) with check (true);
drop policy if exists "inventory_delete" on public.inventory_prices;
create policy "inventory_delete" on public.inventory_prices for delete using (true);

drop policy if exists "grievances_select" on public.grievances;
create policy "grievances_select" on public.grievances for select using (true);
drop policy if exists "grievances_insert" on public.grievances;
create policy "grievances_insert" on public.grievances for insert with check (true);
drop policy if exists "grievances_update" on public.grievances;
create policy "grievances_update" on public.grievances for update using (true) with check (true);
drop policy if exists "grievances_delete" on public.grievances;
create policy "grievances_delete" on public.grievances for delete using (true);

drop policy if exists "audit_logs_select" on public.audit_logs;
create policy "audit_logs_select" on public.audit_logs for select using (true);
drop policy if exists "audit_logs_insert" on public.audit_logs;
create policy "audit_logs_insert" on public.audit_logs for insert with check (true);

-- Storage bucket for citizen grievance photos (matches app uploads).
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'grievance-photos',
  'grievance-photos',
  true,
  10485760,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "grievance_photos_public_read" on storage.objects;
create policy "grievance_photos_public_read"
  on storage.objects for select
  using (bucket_id = 'grievance-photos');

drop policy if exists "grievance_photos_public_insert" on storage.objects;
create policy "grievance_photos_public_insert"
  on storage.objects for insert
  with check (bucket_id = 'grievance-photos');

drop policy if exists "grievance_photos_public_update" on storage.objects;
create policy "grievance_photos_public_update"
  on storage.objects for update
  using (bucket_id = 'grievance-photos')
  with check (bucket_id = 'grievance-photos');

commit;
