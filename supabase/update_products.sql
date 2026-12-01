-- Updates an EXISTING Supabase project to the current Boss Botak menu.
-- Run once in Supabase > SQL Editor. Safe to run again.
-- Products are never deleted (past orders keep their history); old ones are hidden.

-- 1) Names used by earlier versions
update public.products set name = 'Otak-Otak Ikan Original' where name = 'Otak-Otak';
update public.products set name = 'Combo Set' where name = 'Combo Open House';

-- 2) Pepes Ayam: single pieces at RM0.50 (only converts the old 5-piece pack once)
update public.products
   set unit = '1 pc', price = 0.50, cost = 0.30,
       stock = stock * 5, low_stock_threshold = low_stock_threshold * 5
 where name = 'Pepes Ayam' and unit = '5 pcs / pack';

-- 3) Add new menu items that are not there yet
insert into public.products
  (name, category, unit, price, cost, stock, low_stock_threshold, image_url, description, is_active)
select v.* from (values
  ('Otak-Otak Ikan Original', 'Otak-Otak', '10 pcs / pack', 12.00, 6.50, 80, 15, 'asset:otak_otak', 'Lembut! Berperisa! Spicy fish paste wrapped in leaf strips, Johor style. Frozen - grill, pan-fry or air-fry for 8-10 minutes.', true),
  ('Pepes Ayam', 'Pepes', '1 pc', 0.50, 0.30, 40, 50, 'asset:pepes', 'Spiced chicken grilled in banana leaf parcels - a family favourite.', true),
  ('Combo Set', 'Combo', '20 otak-otak + 10 pepes', 50.00, 28.00, 15, 5, 'asset:combo', 'Khas untuk open house! The best of both - sesuai untuk tetamu & keluarga tersayang.', true),
  ('Pisang Salai', 'Snacks', '1 container', 10.00, 6.00, 30, 8, 'asset:pisang_salai', 'Smoked banana - chewy and naturally sweet. Packed in a sealed container.', true),
  ('Bahulu Gulung Sedap', 'Cakes', '1 roll', 6.00, 3.60, 20, 5, 'asset:bahulu_gulung', 'Soft, fluffy bahulu roll with a sweet filling.', true),
  ('Rainbow Cookies', 'Cookies', '± 60 pcs / jar', 29.00, 17.40, 15, 5, 'asset:rainbow_cookies', 'Colourful crunchy cookies, about 60 pieces per jar.', true),
  ('Belinja Flakes', 'Cookies', '± 40 pcs / jar', 30.00, 18.00, 15, 5, 'asset:belinja_flakes', 'Crunchy flakes with dried fruit, about 40 pieces per jar.', true),
  ('Tart Sepit', 'Cookies', '± 40 pcs / jar', 29.00, 17.40, 15, 5, 'asset:tart_sepit', 'Classic pineapple tart, about 40 pieces per jar.', true),
  ('Almond Double Choc', 'Cookies', '± 40 pcs / jar', 30.00, 18.00, 15, 5, 'asset:almond_double_choc', 'Double chocolate cookies with almond, about 40 pieces per jar.', true),
  ('Pineapple Cheese Bar', 'Cookies', '± 40 pcs / jar', 30.00, 18.00, 15, 5, 'asset:pineapple_cheese_bar', 'Pineapple and cheese bars, about 40 pieces per jar.', true),
  ('Popia Cheese', 'Snacks', '1 pack', 0.00, 0.00, 0, 5, 'asset:popia_cheese', 'Price to be confirmed by Boss Botak.', false),
  ('Popia Kacang Tumbuk', 'Snacks', '1 pack', 0.00, 0.00, 0, 5, 'asset:popia_kacang', 'Price to be confirmed by Boss Botak.', false),
  ('Kek Kukus Buah', 'Cakes', '1 pack', 0.00, 0.00, 0, 5, 'asset:kek_kukus', 'Price to be confirmed by Boss Botak.', false),
  ('Stick Oreo', 'Cookies', '1 pack', 0.00, 0.00, 0, 5, 'asset:stick_oreo', 'Price to be confirmed by Boss Botak.', false),
  ('Stick Nestum', 'Cookies', '1 pack', 0.00, 0.00, 0, 5, 'asset:stick_nestum', 'Price to be confirmed by Boss Botak.', false),
  ('Stick Almond', 'Cookies', '1 pack', 0.00, 0.00, 0, 5, 'asset:stick_almond', 'Price to be confirmed by Boss Botak.', false),
  ('Stick Strawberry', 'Cookies', '1 pack', 0.00, 0.00, 0, 5, 'asset:stick_strawberry', 'Price to be confirmed by Boss Botak.', false),
  ('Rempeyek Mini Mix', 'Snacks', '1 pack', 0.00, 0.00, 0, 5, 'asset:rempeyek', 'Price to be confirmed by Boss Botak.', false),
  ('Bangkit Santan', 'Cookies', '1 pack', 0.00, 0.00, 0, 5, 'asset:bangkit', 'Price to be confirmed by Boss Botak.', false),
  ('Kerepek Pisang Tanduk', 'Snacks', '1 pack', 0.00, 0.00, 0, 5, 'asset:kerepek_pisang', 'Price to be confirmed by Boss Botak.', false),
  ('Almond Beryls Crunchy', 'Cookies', '1 pack', 0.00, 0.00, 0, 5, 'asset:almond_beryls', 'Price to be confirmed by Boss Botak.', false),
  ('Kerepek Gunting Berempah', 'Snacks', '1 pack', 0.00, 0.00, 0, 5, 'asset:kerepek_gunting', 'Price to be confirmed by Boss Botak.', false)
) as v(name, category, unit, price, cost, stock, low_stock_threshold, image_url, description, is_active)
where not exists (select 1 from public.products p where p.name = v.name);

-- 4) Hide anything that is not on the menu any more
update public.products set is_active = false where name not in ('Otak-Otak Ikan Original', 'Pepes Ayam', 'Combo Set', 'Pisang Salai', 'Bahulu Gulung Sedap', 'Rainbow Cookies', 'Belinja Flakes', 'Tart Sepit', 'Almond Double Choc', 'Pineapple Cheese Bar', 'Popia Cheese', 'Popia Kacang Tumbuk', 'Kek Kukus Buah', 'Stick Oreo', 'Stick Nestum', 'Stick Almond', 'Stick Strawberry', 'Rempeyek Mini Mix', 'Bangkit Santan', 'Kerepek Pisang Tanduk', 'Almond Beryls Crunchy', 'Kerepek Gunting Berempah');

select name, category, price, is_active from public.products order by is_active desc, category, name;
