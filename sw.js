// Lưu sẵn giao diện để app mở nhanh và mở được khi mạng yếu. Dữ liệu luôn lấy từ máy chủ.
const V='nkb-v10';
const SHELL=['./','index.html','config.js','lang.js','i18n.js','vendor/supabase-2.45.4.js','manifest.webmanifest','icons/icon-192.png','icons/icon-512.png','privacy.html'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(V).then(c=>c.addAll(SHELL)).then(()=>self.skipWaiting()))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==V).map(k=>caches.delete(k)))).then(()=>self.clients.claim()))});
self.addEventListener('fetch',e=>{
  const u=new URL(e.request.url);
  if(e.request.method!=='GET'||u.origin!==location.origin)return;
  // Mạng trước, nếu mất mạng thì dùng bản đã lưu
  e.respondWith(fetch(e.request).then(r=>{if(r.ok){const c=r.clone();caches.open(V).then(x=>x.put(e.request,c))}return r})
    .catch(()=>caches.match(e.request).then(r=>r||caches.match('index.html'))));
});
