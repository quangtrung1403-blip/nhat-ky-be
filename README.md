# Nhật ký của bé (bản web cài được)

App web tĩnh (HTML, JS, không cần build) dùng Supabase làm máy chủ. Cài được lên màn hình điện thoại (PWA).

## Các file
- `index.html`: toàn bộ app (giao diện, đăng nhập, nhiều bé, mời người nhà, nhập CSV từ app cũ).
- `config.js`: Supabase URL và publishable key (công khai được, dữ liệu được bảo vệ bằng RLS).
- `supabase/schema.sql`: bảng, phân quyền, hàm mời người nhà, xóa tài khoản. Chạy trong Supabase SQL Editor.
- `sw.js`, `manifest.webmanifest`, `icons/`: phần để cài lên điện thoại.
- `privacy.html`: chính sách bảo mật (điền email liên hệ trước khi phát hành).
- `vendor/supabase-2.45.4.js`: thư viện supabase-js, để sẵn trong app.

## Cài đặt Supabase (một lần)
1. SQL Editor > New query > dán `supabase/schema.sql` > Run.
2. Authentication > Sign In / Providers > Email: tắt "Confirm email" trong giai đoạn dùng thử
   (máy chủ email miễn phí của Supabase chỉ gửi được vài email mỗi giờ).
3. Authentication > URL Configuration: đặt Site URL là địa chỉ app sau khi đăng lên mạng.

## Dữ liệu
- `babies`: hồ sơ bé, mỗi bé có `invite_code`.
- `members`: ai được vào hồ sơ bé nào, quyền `owner` / `editor` / `viewer`.
- `entries`: mỗi lần ghi (giống sheet Nhật ký). `schedules`: lịch cữ bú theo ngày.
