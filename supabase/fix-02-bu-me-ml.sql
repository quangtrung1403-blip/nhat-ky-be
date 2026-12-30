-- Thêm cột "Bú mẹ (ml)": lượng sữa bé bú được ở mỗi cữ bú mẹ.
-- Chạy trong Supabase > SQL Editor > New query > dán > Run. Chạy lại nhiều lần vẫn an toàn.
alter table public.entries add column if not exists bmml int not null default 0 check (bmml >= 0);
notify pgrst, 'reload schema';
