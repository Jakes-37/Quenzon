-- =====================================================================
-- Migration 003, for a project that already ran schema.sql and migration 002.
-- Adds the Bugesera delivery zones and neighbourhoods, and renames the
-- Kigali zones so the two cities are easy to tell apart.
-- =====================================================================
begin;

update delivery_zones set name = 'Kigali ' || name
where city = 'Kigali' and name not like 'Kigali %';

insert into delivery_zones (name, city, fee_rwf) values
  ('Bugesera Zone 1 (Local Area)', 'Bugesera', 500),
  ('Bugesera Zone 2 (Mid-Local Ring)', 'Bugesera', 1000),
  ('Bugesera Zone 3 (Town / Mid-Ring)', 'Bugesera', 1200),
  ('Bugesera Zone 4 (Far Sectors)', 'Bugesera', 2500);

insert into delivery_areas (zone_id, name)
select z.id, a.area from (values
  ('Bugesera Zone 1 (Local Area)', 'Cyugaro'),
  ('Bugesera Zone 1 (Local Area)', 'Rugarama'),
  ('Bugesera Zone 1 (Local Area)', 'Rwankeli'),
  ('Bugesera Zone 1 (Local Area)', 'Gatoro'),
  ('Bugesera Zone 1 (Local Area)', 'Rubomborana'),
  ('Bugesera Zone 1 (Local Area)', 'Rugunga'),
  ('Bugesera Zone 1 (Local Area)', 'Kidudu'),
  ('Bugesera Zone 1 (Local Area)', 'Nyarunazi'),
  ('Bugesera Zone 1 (Local Area)', 'Nelson Mandela Peace Village'),
  ('Bugesera Zone 2 (Mid-Local Ring)', 'Kibungo'),
  ('Bugesera Zone 2 (Mid-Local Ring)', 'Nyamabuye'),
  ('Bugesera Zone 2 (Mid-Local Ring)', 'Ntarama Health Centre'),
  ('Bugesera Zone 2 (Mid-Local Ring)', 'Santos Home'),
  ('Bugesera Zone 2 (Mid-Local Ring)', 'Nyamata District Hospital'),
  ('Bugesera Zone 3 (Town / Mid-Ring)', 'Nyamata'),
  ('Bugesera Zone 3 (Town / Mid-Ring)', 'Mayange'),
  ('Bugesera Zone 3 (Town / Mid-Ring)', 'Kayenzi'),
  ('Bugesera Zone 3 (Town / Mid-Ring)', 'Kanzenze'),
  ('Bugesera Zone 4 (Far Sectors)', 'Gashora'),
  ('Bugesera Zone 4 (Far Sectors)', 'Mwogo'),
  ('Bugesera Zone 4 (Far Sectors)', 'Juru'),
  ('Bugesera Zone 4 (Far Sectors)', 'Mareba'),
  ('Bugesera Zone 4 (Far Sectors)', 'Ruhuha'),
  ('Bugesera Zone 4 (Far Sectors)', 'Kamabuye'),
  ('Bugesera Zone 4 (Far Sectors)', 'Ngeruka')
) as a(zone, area) join delivery_zones z on z.name = a.zone;

commit;
