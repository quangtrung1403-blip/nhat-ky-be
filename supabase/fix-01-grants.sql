-- Sửa lỗi "Không kết nối được máy chủ": cấp quyền cho người dùng đã đăng nhập
-- đọc/ghi các bảng (dự án Supabase mới không tự cấp quyền này).
-- Chạy trong Supabase > SQL Editor > New query > dán > Run. Chạy lại nhiều lần vẫn an toàn.
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.babies, public.members, public.entries, public.schedules to authenticated;
grant execute on function public.my_role(uuid) to authenticated;
grant execute on function public.join_baby(text) to authenticated;
grant execute on function public.new_invite_code(uuid) to authenticated;
grant execute on function public.delete_my_account() to authenticated;
notify pgrst, 'reload schema';
