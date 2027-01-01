-- =====================================================================
-- Migration 002, for a project that already ran schema.sql.
-- Adds delivery zones and neighbourhoods, the 30-minute cancellation rule
-- and monthly company invoices. Run once in the Supabase SQL Editor.
-- Assumes no addresses exist yet: the old zone column is replaced.
-- =====================================================================
begin;

alter table delivery_zones add constraint delivery_zones_name_key unique (name);

-- Neighbourhoods inside each zone. The customer picks a neighbourhood; its zone sets the fee.
create table delivery_areas (
  id         uuid primary key default gen_random_uuid(),
  zone_id    uuid not null references delivery_zones (id) on delete cascade,
  name       text not null,
  is_active  boolean not null default true,
  unique (zone_id, name)
);

alter table delivery_areas enable row level security;
create policy "read areas"  on delivery_areas for select using (true);
create policy "staff areas" on delivery_areas for all using (is_staff()) with check (is_staff());
grant select on delivery_areas to anon, authenticated;
grant insert, update, delete on delivery_areas to authenticated;
grant all on delivery_areas to service_role;

alter table addresses add column area_id uuid references delivery_areas (id);
alter table addresses alter column area_id set not null;
alter table addresses drop column zone_id;

alter table orders add constraint orders_requested_time_check
  check (order_type = 'subscription' or requested_time is not null);

-- One-off orders can be cancelled until 30 minutes before the chosen delivery time.
create or replace function public.can_cancel_one_off(d date, t time)
returns boolean language sql stable as $$
  select (now() at time zone 'Africa/Kigali') < ((d + t) - interval '30 minutes')
$$;

alter table documents add column period_start date;
alter table documents add column period_end date;
create unique index documents_one_invoice_per_company_month
  on documents (company_id, period_start) where doc_type = 'invoice' and company_id is not null;
alter table orders add column invoice_id uuid references documents (id);
create index on orders (invoice_id);

drop policy "own documents" on documents;
create policy "own documents" on documents for select using (
  is_staff()
  or exists (select 1 from orders o where o.id = documents.order_id and o.customer_id = auth.uid())
  or exists (select 1 from subscriptions s where s.id = documents.subscription_id and s.customer_id = auth.uid())
  or company_id = (select company_id from profiles where id = auth.uid())
);

-- Kigali delivery zones and neighbourhoods. Bugesera zones and fees still to be added.
insert into delivery_zones (name, city, fee_rwf) values
  ('Zone 1 (Inner Ring)', 'Kigali', 1200),
  ('Zone 2 (Mid-Inner Ring)', 'Kigali', 1500),
  ('Zone 3 (Outer Central)', 'Kigali', 2000),
  ('Zone 4 (Extended Perimeter)', 'Kigali', 2500);

insert into delivery_areas (zone_id, name)
select z.id, a.area from (values
  ('Zone 1 (Inner Ring)', 'Remera'),
  ('Zone 1 (Inner Ring)', 'Gisimenti (Remera)'),
  ('Zone 1 (Inner Ring)', 'Prince House (Remera)'),
  ('Zone 1 (Inner Ring)', 'Amahoro (Remera)'),
  ('Zone 1 (Inner Ring)', 'Rukiri (Remera)'),
  ('Zone 1 (Inner Ring)', 'Nyabisindu'),
  ('Zone 1 (Inner Ring)', 'Nyarutarama'),
  ('Zone 1 (Inner Ring)', 'Kimihurura'),
  ('Zone 1 (Inner Ring)', 'Kacyiru'),
  ('Zone 1 (Inner Ring)', 'Kimironko'),
  ('Zone 2 (Mid-Inner Ring)', 'Kibagabaga'),
  ('Zone 2 (Mid-Inner Ring)', 'Gisozi'),
  ('Zone 2 (Mid-Inner Ring)', 'Kanombe'),
  ('Zone 2 (Mid-Inner Ring)', 'Kigali International Airport (Kanombe)'),
  ('Zone 2 (Mid-Inner Ring)', 'Niboye'),
  ('Zone 2 (Mid-Inner Ring)', 'Kabeza'),
  ('Zone 2 (Mid-Inner Ring)', 'Sonatubes'),
  ('Zone 2 (Mid-Inner Ring)', 'Rwandex'),
  ('Zone 3 (Outer Central)', 'Kicukiro Center'),
  ('Zone 3 (Outer Central)', 'Gikondo'),
  ('Zone 3 (Outer Central)', 'Muhima'),
  ('Zone 3 (Outer Central)', 'Kiyovu'),
  ('Zone 3 (Outer Central)', 'Nyarugenge (Town/CBD)'),
  ('Zone 3 (Outer Central)', 'Gitega'),
  ('Zone 3 (Outer Central)', 'Gacuriro'),
  ('Zone 3 (Outer Central)', 'Kagugu'),
  ('Zone 4 (Extended Perimeter)', 'Nyamirambo'),
  ('Zone 4 (Extended Perimeter)', 'Rebero'),
  ('Zone 4 (Extended Perimeter)', 'Kabuga'),
  ('Zone 4 (Extended Perimeter)', 'Bumbogo'),
  ('Zone 4 (Extended Perimeter)', 'Karuruma'),
  ('Zone 4 (Extended Perimeter)', 'Masaka'),
  ('Zone 4 (Extended Perimeter)', 'Mageragere')
) as a(zone, area) join delivery_zones z on z.name = a.zone;

commit;
