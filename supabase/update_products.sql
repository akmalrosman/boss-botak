-- Updates an EXISTING Supabase project to the three-product catalogue.
-- Run once in Supabase > SQL Editor. Safe to run again.
-- Other products are hidden, not deleted, so past orders stay intact.

update public.products set name = 'Otak-Otak' where name = 'Otak-Otak Ikan Original';
update public.products set name = 'Combo Set' where name = 'Combo Open House';

-- Pepes Ayam: from packs of 5 to single pieces at RM0.50.
-- cost 0.30 is a placeholder until the real cost is confirmed.
update public.products
   set unit = '1 pc', price = 0.50, cost = 0.30,
       stock = stock * 5, low_stock_threshold = low_stock_threshold * 5
 where name = 'Pepes Ayam' and unit = '5 pcs / pack';

update public.products set is_active = false
 where name in ('Otak-Otak Pedas Berapi', 'Otak-Otak Party Pack', 'Pepes Ikan Tenggiri');

select name, unit, price, cost, stock, is_active from public.products order by is_active desc, name;
