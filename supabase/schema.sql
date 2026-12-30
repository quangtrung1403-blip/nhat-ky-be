-- Nhật ký của bé: cấu trúc dữ liệu cho Supabase
-- Cách chạy: Supabase > SQL Editor > New query > dán toàn bộ file này > Run.
-- Chạy lại nhiều lần vẫn an toàn.

create extension if not exists pgcrypto;

-- Mỗi bé là một "hồ sơ" có thể chia sẻ cho nhiều người trong gia đình.
create table if not exists public.babies (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 60),
  birth date,
  invite_code text unique not null default upper(substr(replace(gen_random_uuid()::text,'-',''),1,8)),
  created_by uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

-- Ai được xem / ghi hồ sơ bé nào. role: owner | editor | viewer
create table if not exists public.members (
  baby_id uuid not null references public.babies(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'editor' check (role in ('owner','editor','viewer')),
  email text,
  created_at timestamptz not null default now(),
  primary key (baby_id, user_id)
);

-- Mỗi lần ghi (giống một dòng trong sheet Nhật ký)
create table if not exists public.entries (
  id uuid primary key default gen_random_uuid(),
  baby_id uuid not null references public.babies(id) on delete cascade,
  d text not null check (d ~ '^\d{4}-\d{2}-\d{2}$'),
  t text not null check (t ~ '^\d{2}:\d{2}$'),
  bm int not null default 0 check (bm >= 0),
  bmml int not null default 0 check (bmml >= 0),
  bb int not null default 0 check (bb >= 0),
  mk int not null default 0 check (mk >= 0),
  vat int not null default 0 check (vat >= 0),
  te boolean not null default false,
  i boolean not null default false,
  ns text not null default '',
  nd text not null default '',
  note text not null default '' check (char_length(note) <= 500),
  at bigint,
  created_by uuid default auth.uid() references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);
create index if not exists entries_baby_d on public.entries (baby_id, d);

-- Lịch cữ bú theo ngày
create table if not exists public.schedules (
  baby_id uuid not null references public.babies(id) on delete cascade,
  d text not null check (d ~ '^\d{4}-\d{2}-\d{2}$'),
  first text,
  every int,
  n_first text,
  n_every int,
  at bigint,
  primary key (baby_id, d)
);

-- ---------- Quyền truy cập ----------
create or replace function public.my_role(b uuid) returns text
language sql stable security definer set search_path = public as $$
  select role from public.members where baby_id = b and user_id = auth.uid()
$$;

alter table public.babies enable row level security;
alter table public.members enable row level security;
alter table public.entries enable row level security;
alter table public.schedules enable row level security;

drop policy if exists babies_read on public.babies;
create policy babies_read on public.babies for select using (public.my_role(id) is not null or created_by = auth.uid());
drop policy if exists babies_insert on public.babies;
create policy babies_insert on public.babies for insert with check (created_by = auth.uid());
drop policy if exists babies_update on public.babies;
create policy babies_update on public.babies for update using (public.my_role(id) = 'owner');
drop policy if exists babies_delete on public.babies;
create policy babies_delete on public.babies for delete using (public.my_role(id) = 'owner');

drop policy if exists members_read on public.members;
create policy members_read on public.members for select using (public.my_role(baby_id) is not null);
drop policy if exists members_owner on public.members;
create policy members_owner on public.members for update using (public.my_role(baby_id) = 'owner');
drop policy if exists members_delete on public.members;
create policy members_delete on public.members for delete using (public.my_role(baby_id) = 'owner' or user_id = auth.uid());

drop policy if exists entries_read on public.entries;
create policy entries_read on public.entries for select using (public.my_role(baby_id) is not null);
drop policy if exists entries_write on public.entries;
create policy entries_write on public.entries for insert with check (public.my_role(baby_id) in ('owner','editor'));
drop policy if exists entries_update on public.entries;
create policy entries_update on public.entries for update using (public.my_role(baby_id) in ('owner','editor'));
drop policy if exists entries_delete on public.entries;
create policy entries_delete on public.entries for delete using (public.my_role(baby_id) in ('owner','editor'));

drop policy if exists sched_read on public.schedules;
create policy sched_read on public.schedules for select using (public.my_role(baby_id) is not null);
drop policy if exists sched_write on public.schedules;
create policy sched_write on public.schedules for insert with check (public.my_role(baby_id) in ('owner','editor'));
drop policy if exists sched_update on public.schedules;
create policy sched_update on public.schedules for update using (public.my_role(baby_id) in ('owner','editor'));
drop policy if exists sched_delete on public.schedules;
create policy sched_delete on public.schedules for delete using (public.my_role(baby_id) in ('owner','editor'));

-- Người tạo hồ sơ bé tự động là owner
create or replace function public.on_baby_created() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.members (baby_id, user_id, role, email)
  values (new.id, new.created_by, 'owner', (select email from auth.users where id = new.created_by))
  on conflict do nothing;
  return new;
end $$;
drop trigger if exists baby_owner on public.babies;
create trigger baby_owner after insert on public.babies for each row execute function public.on_baby_created();

-- Vào hồ sơ bé bằng mã mời
create or replace function public.join_baby(code text) returns uuid
language plpgsql security definer set search_path = public as $$
declare b uuid;
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  select id into b from public.babies where invite_code = upper(trim(code));
  if b is null then raise exception 'bad_code'; end if;
  insert into public.members (baby_id, user_id, role, email)
  values (b, auth.uid(), 'editor', (select email from auth.users where id = auth.uid()))
  on conflict do nothing;
  return b;
end $$;

-- Tạo mã mời mới (mã cũ hết hiệu lực)
create or replace function public.new_invite_code(b uuid) returns text
language plpgsql security definer set search_path = public as $$
declare c text := upper(substr(replace(gen_random_uuid()::text,'-',''),1,8));
begin
  if public.my_role(b) <> 'owner' then raise exception 'not_owner'; end if;
  update public.babies set invite_code = c where id = b;
  return c;
end $$;

-- Xóa tài khoản và toàn bộ hồ sơ bé mà người này là owner (yêu cầu của App Store)
create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  delete from public.babies where id in (select baby_id from public.members where user_id = auth.uid() and role = 'owner');
  delete from auth.users where id = auth.uid();
end $$;

revoke all on function public.join_baby(text) from public, anon;
grant execute on function public.join_baby(text) to authenticated;
revoke all on function public.new_invite_code(uuid) from public, anon;
grant execute on function public.new_invite_code(uuid) to authenticated;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- Quyền đọc/ghi cho người dùng đã đăng nhập (RLS vẫn giới hạn theo từng bé)
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.babies, public.members, public.entries, public.schedules to authenticated;
grant execute on function public.my_role(uuid) to authenticated;
grant execute on function public.join_baby(text) to authenticated;
grant execute on function public.new_invite_code(uuid) to authenticated;
grant execute on function public.delete_my_account() to authenticated;
notify pgrst, 'reload schema';

-- Cập nhật ngay trên mọi máy trong gia đình
do $$ begin
  begin alter publication supabase_realtime add table public.entries; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.schedules; exception when duplicate_object then null; end;
end $$;
alter table public.entries replica identity full;
alter table public.schedules replica identity full;

-- Dự án đã tạo trước khi có cột bmml: chạy supabase/fix-02-bu-me-ml.sql
alter table public.entries add column if not exists bmml int not null default 0 check (bmml >= 0);
