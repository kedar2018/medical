-- Creates or updates a demo delivery user for login testing.
-- Login: delivery@demo.com / demo123

insert into public.users (
  email,
  password_hash,
  role,
  approved,
  name,
  shop_name,
  phone,
  license_no
)
select
  'delivery@demo.com',
  'demo123',
  'delivery',
  true,
  'Demo Delivery User',
  'Delivery Hub',
  '9000000000',
  'N/A'
where not exists (
  select 1 from public.users where email = 'delivery@demo.com'
);

update public.users
set
  password_hash = 'demo123',
  role = 'delivery',
  approved = true,
  name = coalesce(name, 'Demo Delivery User'),
  shop_name = coalesce(shop_name, 'Delivery Hub')
where email = 'delivery@demo.com';
