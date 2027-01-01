-- =====================================================================
-- Quenzon Links: database schema for Supabase (PostgreSQL)
-- Run this once in the Supabase SQL editor on a fresh project.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. ENUMS
-- ---------------------------------------------------------------------
create type user_role as enum (
  'customer', 'restaurant', 'rider',
  'marketing_manager', 'product_manager', 'super_admin'
);
create type customer_status as enum ('student', 'employee', 'small_team', 'company');
create type dietary_type    as enum ('vegetarian', 'non_vegetarian');
create type subscription_status as enum ('pending_payment', 'active', 'paused', 'ended', 'cancelled');
create type order_type as enum ('one_off', 'company', 'subscription');
-- Internal statuses. Customers only ever see "pending" or "delivered"
-- (see the customer_order_status view below).
create type order_status as enum (
  'scheduled', 'received', 'cooking', 'out_for_delivery',
  'delivered', 'skipped', 'cancelled'
);
create type payment_method as enum ('mtn_momo', 'airtel_money', 'card');
create type payment_status as enum ('pending', 'successful', 'failed', 'refunded');
create type document_type  as enum ('receipt', 'invoice');

-- ---------------------------------------------------------------------
-- 2. PEOPLE AND COMPANIES
-- ---------------------------------------------------------------------
create table companies (
  id            uuid primary key default gen_random_uuid(),
  name          text not null,
  tin           text,                        -- tax number, needed for EBM invoices
  billing_email text,
  phone         text,
  created_at    timestamptz not null default now()
);

create table restaurants (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  phone      text,
  is_active  boolean not null default true,
  created_at timestamptz not null default now()
);

-- One row per logged-in user. Linked to Supabase's built-in auth.users table.
create table profiles (
  id                  uuid primary key references auth.users (id) on delete cascade,
  full_name           text not null,
  phone               text,
  role                user_role not null default 'customer',
  customer_status     customer_status,                  -- self-declared, not verified
  dietary_preference  dietary_type,
  preferred_language  text not null default 'en' check (preferred_language in ('en', 'fr')),
  company_id          uuid references companies (id),
  restaurant_id       uuid references restaurants (id), -- set for role = 'restaurant'
  created_at          timestamptz not null default now()
);

-- A company account is one login, controlled by the employee the company chose.
create unique index profiles_one_login_per_company on profiles (company_id) where company_id is not null;

-- ---------------------------------------------------------------------
-- 3. DELIVERY
-- ---------------------------------------------------------------------
create table delivery_zones (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,                 -- e.g. a Kigali sector or neighbourhood
  city       text not null default 'Kigali',
  fee_rwf    integer not null check (fee_rwf >= 0),
  is_active  boolean not null default true
);

-- Kigali addresses work by landmark and map pin, so there are no street or postal fields.
create table addresses (
  id             uuid primary key default gen_random_uuid(),
  profile_id     uuid references profiles (id) on delete cascade,  -- null for guest orders
  zone_id        uuid not null references delivery_zones (id),
  label          text,                      -- "Home", "Office"
  landmark_notes text not null,
  latitude       double precision,
  longitude      double precision,
  contact_phone  text,
  created_at     timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- 4. MENU AND PLANS
-- ---------------------------------------------------------------------
create table meals (
  id              uuid primary key default gen_random_uuid(),
  restaurant_id   uuid not null references restaurants (id),
  name_en         text not null,
  name_fr         text,
  description_en  text,
  description_fr  text,
  ingredients_en  text[] not null default '{}',
  ingredients_fr  text[] not null default '{}',
  allergens       text[] not null default '{}',
  dietary_type    dietary_type not null,
  price_rwf       integer not null check (price_rwf > 0),   -- used for one-off orders
  photo_url       text,
  is_available    boolean not null default true,            -- false = sold out
  created_at      timestamptz not null default now()
);

create table plans (
  id               uuid primary key default gen_random_uuid(),
  code             text not null unique,
  name_en          text not null,
  name_fr          text not null,
  meals_included   integer not null check (meals_included > 0),  -- one lunch per delivery day
  includes_weekends boolean not null,
  price_rwf        integer not null check (price_rwf > 0),
  is_active        boolean not null default true
);

-- A plan covers meals_included delivery days, counted forward from the start date
-- and skipping weekends when includes_weekends is false. No discounts for now.

-- ---------------------------------------------------------------------
-- 5. SUBSCRIPTIONS AND ORDERS
-- ---------------------------------------------------------------------
-- No automatic renewal: when end_date passes, a scheduled job sets status = 'ended'
-- and the customer is asked to pay again.
create table subscriptions (
  id           uuid primary key default gen_random_uuid(),
  customer_id  uuid not null references profiles (id),
  plan_id      uuid not null references plans (id),
  address_id   uuid not null references addresses (id),
  start_date   date not null,
  end_date     date not null,               -- last delivery day; paused or skipped days are lost, so it never moves
  status       subscription_status not null default 'pending_payment',
  price_rwf    integer not null,            -- price at purchase time, kept even if plan prices change
  delivery_fee_rwf integer not null default 0, -- delivery fee for the whole plan, based on the delivery zone
  cancelled_at timestamptz,                 -- cancelling gives no refund
  created_at   timestamptz not null default now(),
  check (end_date >= start_date)
);

-- Every delivery is an order: one-off, company, or one day of a subscription.
-- This keeps the kitchen list, rider list, tracking and receipts in one place.
create table orders (
  id               uuid primary key default gen_random_uuid(),
  order_type       order_type not null,
  customer_id      uuid references profiles (id),            -- null for guests
  guest_name       text,
  guest_phone      text,
  guest_email      text,
  company_id       uuid references companies (id),
  subscription_id  uuid references subscriptions (id),
  address_id       uuid references addresses (id),
  rider_id         uuid references profiles (id),
  delivery_date    date not null,
  requested_time   time,                                     -- time chosen for one-off and company orders; subscriptions use the fixed 11:40-12:30 window
  headcount        integer check (headcount > 0),            -- company orders
  status           order_status not null default 'received',
  subtotal_rwf     integer not null default 0,
  delivery_fee_rwf integer not null default 0,               -- 0 for subscription deliveries (the fee is on the plan)
  total_rwf        integer not null default 0,
  tracking_code    text not null unique default substr(replace(gen_random_uuid()::text, '-', ''), 1, 12),
  notes            text,
  created_at       timestamptz not null default now(),
  -- a guest order needs contact details; any other order needs a customer
  check (customer_id is not null or (guest_phone is not null and guest_name is not null)),
  check (order_type <> 'subscription' or subscription_id is not null)
);

create table order_items (
  id             uuid primary key default gen_random_uuid(),
  order_id       uuid not null references orders (id) on delete cascade,
  meal_id        uuid not null references meals (id),
  quantity       integer not null default 1 check (quantity > 0),
  unit_price_rwf integer not null check (unit_price_rwf >= 0)
);

-- ---------------------------------------------------------------------
-- 6. PAYMENTS AND DOCUMENTS
-- ---------------------------------------------------------------------
create table payments (
  id              uuid primary key default gen_random_uuid(),
  order_id        uuid references orders (id),
  subscription_id uuid references subscriptions (id),
  method          payment_method not null,
  amount_rwf      integer not null check (amount_rwf > 0),
  status          payment_status not null default 'pending',
  provider        text not null default 'flutterwave',
  provider_ref    text unique,                  -- transaction id from the provider
  provider_payload jsonb,                       -- raw webhook data, for debugging
  paid_at         timestamptz,
  created_at      timestamptz not null default now(),
  check (order_id is not null or subscription_id is not null)
);

create sequence document_number_seq start 1000;

create table documents (
  id              uuid primary key default gen_random_uuid(),
  doc_type        document_type not null,
  doc_number      text not null unique default ('QL-' || nextval('document_number_seq')),
  payment_id      uuid references payments (id),
  order_id        uuid references orders (id),
  subscription_id uuid references subscriptions (id),
  company_id      uuid references companies (id),
  customer_tin    text,
  amount_rwf      integer not null,
  ebm_reference   text,                         -- filled in by the CTO after issuing the EBM invoice
  pdf_url         text,
  issued_at       timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- 7. CONTACT FORM AND NOTIFICATION LOG
-- ---------------------------------------------------------------------
create table contact_messages (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  email      text,
  phone      text,
  message    text not null,
  handled    boolean not null default false,
  created_at timestamptz not null default now()
);

create table notification_log (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid references profiles (id),
  channel     text not null check (channel in ('email', 'sms')),
  template    text not null,        -- e.g. 'subscription_renewal', 'order_confirmation'
  status      text not null default 'queued' check (status in ('queued', 'sent', 'failed')),
  created_at  timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- 8. INDEXES
-- ---------------------------------------------------------------------
create index on orders (delivery_date, status);
create index on orders (customer_id);
create index on orders (subscription_id);
create index on order_items (order_id);
create index on subscriptions (customer_id, status);
create index on subscriptions (end_date) where status = 'active';
create index on meals (restaurant_id);
create index on payments (order_id);
create index on payments (subscription_id);

-- ---------------------------------------------------------------------
-- 9. HELPER FUNCTIONS
-- ---------------------------------------------------------------------
create or replace function public.current_user_role()
returns user_role language sql stable security definer set search_path = public as $$
  select role from profiles where id = auth.uid()
$$;

create or replace function public.is_staff()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(
    (select role in ('marketing_manager', 'product_manager', 'super_admin')
       from profiles where id = auth.uid()),
    false)
$$;

-- True when the logged-in restaurant user cooks at least one meal in this order.
-- Written as a security definer function so the orders and order_items access
-- rules do not call each other in a loop.
create or replace function public.restaurant_has_order(oid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1
    from order_items oi
    join meals m on m.id = oi.meal_id
    join profiles p on p.restaurant_id = m.restaurant_id
    where oi.order_id = oid and p.id = auth.uid())
$$;

-- Customers may change, skip or pause a delivery until the day before it.
-- Server functions must call this before accepting any change.
create or replace function public.can_change_delivery(d date)
returns boolean language sql stable as $$
  select (now() at time zone 'Africa/Kigali')::date < d
$$;

-- Stops customers from promoting themselves or verifying their own status.
create or replace function public.protect_profile_fields()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not exists (
       select 1 from profiles where id = auth.uid() and role = 'super_admin') then
    if new.role is distinct from old.role
       or new.restaurant_id is distinct from old.restaurant_id
       or new.company_id is distinct from old.company_id then
      raise exception 'Only a super admin can change role, company or restaurant';
    end if;
  end if;
  return new;
end $$;

create trigger profiles_protect before update on profiles
  for each row execute function protect_profile_fields();

-- Creates a profile automatically when someone signs up.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, full_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', ''));
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function handle_new_user();

-- ---------------------------------------------------------------------
-- 10. VIEWS (reports and kitchen list)
-- security_invoker makes each view respect the caller's access rules.
-- ---------------------------------------------------------------------

-- Customers see "pending" for every stage except delivered.
create view customer_order_status with (security_invoker = true) as
select id, tracking_code, delivery_date, total_rwf,
       case when status = 'delivered' then 'delivered'
            when status in ('skipped', 'cancelled') then status::text
            else 'pending' end as display_status
from orders;

-- What each restaurant must cook, per delivery date.
create view restaurant_cooking_list with (security_invoker = true) as
select o.delivery_date, m.restaurant_id, m.id as meal_id, m.name_en as meal,
       sum(oi.quantity) as portions
from orders o
join order_items oi on oi.order_id = o.id
join meals m on m.id = oi.meal_id
where o.status in ('scheduled', 'received', 'cooking')
group by o.delivery_date, m.restaurant_id, m.id, m.name_en;

create view report_daily_orders with (security_invoker = true) as
select delivery_date, count(*) as orders, sum(total_rwf) as sales_rwf
from orders
where status <> 'cancelled'
group by delivery_date;

create view report_popular_meals with (security_invoker = true) as
select m.id as meal_id, m.name_en as meal, sum(oi.quantity) as portions_sold
from order_items oi
join meals m on m.id = oi.meal_id
join orders o on o.id = oi.order_id
where o.status = 'delivered'
group by m.id, m.name_en;

create view report_active_subscribers with (security_invoker = true) as
select count(distinct customer_id) as active_subscribers
from subscriptions
where status in ('active', 'paused');

-- ---------------------------------------------------------------------
-- 11. ROW LEVEL SECURITY
-- Writes to orders, payments and subscriptions go through server functions
-- using the service role key (which bypasses these rules), so customers
-- get read access only. Never put the service role key in front-end code.
-- ---------------------------------------------------------------------
alter table profiles          enable row level security;
alter table companies         enable row level security;
alter table restaurants       enable row level security;
alter table delivery_zones    enable row level security;
alter table addresses         enable row level security;
alter table meals             enable row level security;
alter table plans             enable row level security;
alter table subscriptions     enable row level security;
alter table orders            enable row level security;
alter table order_items       enable row level security;
alter table payments          enable row level security;
alter table documents         enable row level security;
alter table contact_messages  enable row level security;
alter table notification_log  enable row level security;

-- profiles
create policy "own profile" on profiles for select using (id = auth.uid() or is_staff());
create policy "update own profile" on profiles for update using (id = auth.uid() or is_staff());

-- public catalogue: anyone can read, only staff can change
create policy "read meals"  on meals  for select using (true);
create policy "staff meals" on meals  for all using (is_staff()) with check (is_staff());
create policy "read plans"  on plans  for select using (true);
create policy "staff plans" on plans  for all using (is_staff()) with check (is_staff());
create policy "read zones"  on delivery_zones for select using (true);
create policy "staff zones" on delivery_zones for all using (is_staff()) with check (is_staff());

-- restaurants and companies
create policy "read restaurants" on restaurants for select using (true);
create policy "staff restaurants" on restaurants for all using (is_staff()) with check (is_staff());
create policy "own company" on companies for select
  using (is_staff() or id = (select company_id from profiles where id = auth.uid()));
create policy "staff companies" on companies for all using (is_staff()) with check (is_staff());

-- addresses
create policy "own addresses" on addresses for all
  using (profile_id = auth.uid() or is_staff())
  with check (profile_id = auth.uid() or is_staff());

-- subscriptions
create policy "own subscriptions" on subscriptions for select
  using (customer_id = auth.uid() or is_staff());

-- orders: customers see their own, riders see theirs, restaurants see orders with their meals
create policy "orders read" on orders for select using (
  customer_id = auth.uid()
  or rider_id = auth.uid()
  or is_staff()
  or restaurant_has_order(id)
);
create policy "staff update orders" on orders for update using (is_staff()) with check (is_staff());
create policy "rider update orders" on orders for update
  using (rider_id = auth.uid()) with check (rider_id = auth.uid());

create policy "order items read" on order_items for select using (
  exists (select 1 from orders o where o.id = order_items.order_id)
);

-- payments and documents: own records, staff see all
create policy "own payments" on payments for select using (
  is_staff()
  or exists (select 1 from orders o where o.id = payments.order_id and o.customer_id = auth.uid())
  or exists (select 1 from subscriptions s where s.id = payments.subscription_id and s.customer_id = auth.uid())
);
create policy "own documents" on documents for select using (
  is_staff()
  or exists (select 1 from orders o where o.id = documents.order_id and o.customer_id = auth.uid())
  or exists (select 1 from subscriptions s where s.id = documents.subscription_id and s.customer_id = auth.uid())
);

-- contact form: anyone can send, only staff can read
create policy "send contact message" on contact_messages for insert with check (true);
create policy "staff read contact messages" on contact_messages for select using (is_staff());
create policy "staff notification log" on notification_log for select using (is_staff());

-- ---------------------------------------------------------------------
-- 11b. DATA API ACCESS (GRANTS)
-- New Supabase projects do not expose new tables to the Data API automatically,
-- so each role is given only the access it needs. Row Level Security above
-- still decides which rows each person can touch.
-- ---------------------------------------------------------------------
grant usage on schema public to anon, authenticated, service_role;

-- Server functions (service role key) can use everything.
grant all on all tables    in schema public to service_role;
grant all on all sequences in schema public to service_role;

-- Visitors who are not logged in: browse the menu, plans, zones; send the contact form.
grant select on meals, plans, delivery_zones, restaurants to anon;
grant insert on contact_messages to anon;

-- Logged-in users (customers, riders, restaurants, staff). Policies narrow this per role.
grant select on meals, plans, delivery_zones, restaurants, companies,
                profiles, subscriptions, orders, order_items, payments, documents,
                notification_log to authenticated;
grant select, insert, update, delete on addresses to authenticated;
grant update on profiles to authenticated;
grant insert, update, delete on meals, plans, delivery_zones,
                                restaurants, companies to authenticated;   -- staff only, enforced by policies
grant update on orders to authenticated;                                   -- staff and riders, enforced by policies
grant select, insert on contact_messages to authenticated;                 -- only staff can read, enforced by policies
grant select on customer_order_status, restaurant_cooking_list, report_daily_orders,
                report_popular_meals, report_active_subscribers to authenticated;

-- ---------------------------------------------------------------------
-- 12. STARTING DATA
-- ---------------------------------------------------------------------
insert into plans (code, name_en, name_fr, meals_included, includes_weekends, price_rwf) values
  ('daily',          'Daily',                     'Quotidien',                      1, true,    5000),
  ('week_5',         '5-day week (Mon-Fri)',      'Semaine de 5 jours',             5, false,  25000),
  ('week_7',         '7-day week',                'Semaine de 7 jours',             7, true,   35000),
  ('month_weekdays', '30-day month, no weekends', 'Mois de 30 jours, sans week-ends', 22, false, 110000),
  ('month_30',       '30-day month',              'Mois de 30 jours',              30, true,  150000);
