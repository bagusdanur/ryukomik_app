# Analisis backend mandiri dan premium manual

Tanggal pemeriksaan dan implementasi: 1 Oktober 2026. Analisis awal dilakukan
read-only; setelah instruksi pengerjaan, backend tahap pertama sudah dideploy.

## Status implementasi

- API aktif: `https://ryukomik.my.id/api/app/v1`, PostgreSQL lokal database
  `ryukomik_app`, schema `app_private`, PM2 `ryukomik-app-api`, port localhost 3088.
- Premium manual Rp10.000/30 hari, QRIS `/qris10k.jpeg`, upload bukti privat,
  persetujuan/penolakan admin dan riwayat permintaan. Persetujuan memakai
  transaksi dan lock untuk mencegah pemberian premium ganda.
- Premium web **dihubungkan**, aktif di web dan APK. Verifikasi sesi web di
  server, kode sekali pakai 10 menit, satu akun web untuk satu akun APK.
  Hak premium web dibaca kembali sehingga pencabutan/masa berakhir ikut berlaku.
- Notifikasi PostgreSQL: pengumuman, hasil review pembayaran, penghubungan
  premium dan chapter baru untuk bookmark. Status baca per akun, pagination,
  cache offline dan retry. Belum ada push FCM atau notifikasi status bug report.
- Dashboard admin APK existing mendapat panel Pengelolaan Aplikasi: pembayaran,
  pengumuman, akun terhubung dan config/update. Tab lama tetap dipertahankan.
  Pengelolaan premium lama pada tab pengguna masih menyasar profil Supabase;
  gunakan panel pembayaran baru untuk permintaan premium PostgreSQL.
- Login, profil dasar, komentar, XP/ranking dan laporan bug masih memakai
  Supabase. Ini migrasi bertahap, belum bebas Supabase sepenuhnya.
- Backup database diuji restore ke database review terpisah dan salinan bootstrap
  disimpan di `backups/app-bootstrap-20261001.dump`. Jadwal server: backup harian,
  cleanup bukti request yang sudah direview setelah 90 hari, worker chapter
  setiap 5 menit (maksimal 10 komik, jeda pemeriksaan per komik 30 menit).
- Verifikasi: 8 tes Flutter, 3 tes backend termasuk PostgreSQL nyata, analyzer
  tanpa masalah; health, paket, halaman penghubungan dan QRIS HTTP 200,
  endpoint admin menolak akses tanpa login. Pembayaran nyata dan penghubungan
  akun pengguna masih perlu uji penerimaan; belum ada benchmark beban.
- Perbaikan backend konten existing: tambah route `/kiryuu/home` yang sebelumnya
  404, memakai scraper daftar terbaru yang sudah tersedia. Beranda mengembalikan
  24 komik; seksi populer kosong sampai sumber ranking tersedia. Detail/chapter
  dan AJAX daftar chapter kini memakai `KIRYUU_BASE_URL` v7, menggantikan alamat
  v6 lama. Model response/endpoint APK dipertahankan. Backup file sebelum perubahan:
  `/home/ryukomik/deploy-backups/kiryuu-home-index.original.js`; review perubahan
  berikutnya sebelum memakai file itu untuk rollback.

Aktifkan integrasi pada run/build:

```sh
flutter run --dart-define=APP_BACKEND_URL=https://ryukomik.my.id/api/app/v1
flutter build apk --release --dart-define=APP_BACKEND_URL=https://ryukomik.my.id/api/app/v1
```

Tanpa define tersebut aplikasi menggunakan jalur lama. Build Android mengunci
Start.io native SDK 5.2.6 karena dependency dinamis plugin mengambil 5.3.2 yang
memerlukan compile SDK 37, sementara proyek memakai SDK 36.

Bagian analisis/rencana di bawah adalah acuan awal; status di atas berlaku
untuk fitur yang sudah diimplementasikan.

## Temuan yang terverifikasi

- VPS: RAM total sekitar 7,9 GB, available sekitar 3,7 GB pada saat pemeriksaan.
  Swap terpakai sekitar 969 MB. Disk root terpakai 85%, tersisa sekitar 8,8 GB.
  Angka ini snapshot, bukan hasil load test.
- PostgreSQL 14.24 sudah aktif. `listen_addresses=localhost`,
  `shared_buffers=128 MB`, `work_mem=4 MB`, `max_connections=100`.
- Web berada di `/home/ryukomik/ryukomik`, berbasis Next.js dan memiliki
  `src/lib/social/db.ts` dengan pool `pg` (default maksimum 10 koneksi).
- Database sosial yang ditunjuk konfigurasi web berukuran sekitar 14 MB.
  Tabel sosial, notifikasi, pengumuman dan kuota download sudah ada di sana.
- `/home/ryukomik/ryukomik-project-db` memiliki service Express + PostgreSQL
  untuk project. Backup project dijadwalkan lewat cron pukul 02:30 menurut
  konfigurasi cron host. Jadwal bukan bukti backup atau restore berhasil.
  Backup database sosial belum terverifikasi.
- Web memiliki alur QRIS statis, unggah bukti, request pending, approve/reject
  admin, dan pemberitahuan. `premium_requests`, profil/role, serta login
  masih bergantung pada Supabase.
- Web mengunggah bukti ke ImgBB; untuk sistem baru, gunakan penyimpanan bukti
  privat dengan akses terautentikasi dan masa retensi yang ditetapkan.
- RPC approve manual pada kode migrasi web sudah mengunci request dan profil
  dengan `FOR UPDATE`. Eksekusi RPC dibatasi ke `service_role`.
  Ini pemeriksaan kode migrasi, bukan konfirmasi definisi RPC database live.
- Web dan Flutter memakai project Supabase berbeda. Web menggunakan
  `is_premium`/`premium_until`, Flutter menggunakan
  `premium_tier`/`premium_expires_at`. Pembelian web tidak otomatis berarti
  premium Flutter aktif. Identitas pengguna juga perlu dipetakan dengan aman.
- Harga paket Flutter tertulis Rp15.000; web mempunyai beberapa pilihan paket
  dan aset QRIS tersendiri. Paket aplikasi perlu ditentukan sebelum digunakan.

## Rekomendasi

Gunakan PostgreSQL yang sudah ada di VPS, dengan database/role khusus data
aplikasi, dan API backend sebagai satu-satunya akses Flutter ke database.
Berbagi instance PostgreSQL tidak berarti mencampur seluruh tabel aplikasi
dengan tabel project atau sosial. Pilihan pemisahan final perlu mengikuti
rencana akun bersama web dan aplikasi.

SQLite layak untuk backend kecil, tetapi untuk layanan gabungan web/aplikasi
yang menulis komentar, progres, notifikasi dan transaksi, PostgreSQL lebih
sesuai serta sudah tersedia. SQLite hanya memiliki satu writer bersamaan.
Tidak diperlukan instalasi Supabase self-hosted untuk memenuhi tujuan ini.

Tetap gunakan Hive untuk history, bookmark dan progres lokal Flutter.
Pertahankan API konten komik existing; migrasi data akun tidak perlu mengubah
endpoint konten atau response modelnya.

## Alur premium yang diusulkan

1. Pengguna login dan memilih paket; server menentukan harga/durasi paket.
2. Server membuat order dengan snapshot harga/durasi dan status menunggu bukti.
3. Aplikasi menampilkan QRIS resmi, nominal, dan ID order.
4. Pengguna mengunggah bukti; server membatasi ukuran dan memvalidasi isi file.
5. Order masuk antrean review admin. Bukti saja tidak mengaktifkan premium.
6. Admin memeriksa mutasi pembayaran, lalu approve atau reject.
7. Approve mengunci order dan akun dalam satu transaksi, hanya memproses
   order pending, menambah masa aktif dari maksimum waktu sekarang dan masa
   aktif sebelumnya, serta mencatat admin/waktu/keputusan. Klik ulang tidak
   menambah durasi lagi.
8. Aplikasi mengambil status terbaru saat kembali ke foreground; notifikasi
   dikirim setelah commit. Gagal notifikasi tidak membatalkan premium.

Data minimal: akun dan mapping identitas, paket premium, order, referensi bukti
privat, masa aktif premium, dan audit keputusan. Donasi dicatat terpisah dari
premium agar tidak mengaktifkan hak premium tanpa aturan yang disepakati.

## Ide tambahan: transfer premium web ke APK Ryukomik

Ide ini bisa diterapkan meskipun akun web dan APK berada di sistem berbeda.
Di APK tersedia tombol **Transfer Premium dari Web**. Tombol membuka web
Ryukomik, pengguna login ke akun web pemilik premium, lalu menyetujui transfer
ke akun APK yang memulai permintaan. Backend memeriksa premium langsung dari
data akun web yang terautentikasi; APK tidak menentukan sendiri masa aktifnya.

### Arti transfer yang perlu ditetapkan

- **Pindahkan premium:** sisa masa aktif web dipindahkan ke APK, lalu hak
  premium web untuk masa tersebut berakhir. Ini usulan awal untuk istilah
  transfer; pengguna harus melihat konsekuensinya sebelum konfirmasi.
- **Hubungkan premium:** premium yang sama berlaku di web dan APK, dengan
  satu tanggal kedaluwarsa dan satu sumber status. Jika maksudnya tetap bisa
  premium di kedua tempat, gunakan model ini dan label **Hubungkan Premium Web**.

Pilihan bisnis ini belum diputuskan. Menghubungkan akun tidak boleh dianggap
otomatis menambah durasi premium. Untuk model pindah, kebijakan awal yang
diusulkan adalah mempertahankan tanggal kedaluwarsa web dan hanya menerima
transfer ke akun APK yang belum premium. Penggabungan masa aktif, premium
tanpa batas waktu, serta transfer balik perlu aturan terpisah sebelum dibuka.

### Alur pengguna yang diusulkan

1. Pengguna login di APK dan menekan tombol transfer.
2. API membuat permintaan transfer berumur singkat, terikat pada akun APK
   tersebut. APK menyimpan identitas permintaan untuk mengecek hasilnya.
3. Browser membuka halaman transfer resmi web memakai kode acak sekali pakai.
   Token login APK atau web tidak dimasukkan ke URL.
4. Pengguna login di web. Web menampilkan akun sumber, akun APK tujuan,
   tanggal kedaluwarsa premium, dan konsekuensi transfer.
5. Pengguna menekan konfirmasi. Server memverifikasi kepemilikan kedua akun,
   membaca status premium terbaru, serta menolak premium yang kedaluwarsa,
   permintaan yang sudah dipakai, dan tujuan yang tidak memenuhi aturan.
6. Backend mencatat transfer dan menerapkan hak premium sesuai model yang
   dipilih. Klik ganda atau request ulang menghasilkan transfer yang sama,
   bukan penambahan durasi baru.
7. Browser menawarkan kembali ke APK melalui app link/deep link. APK mengambil
   status dari API dengan sesi APK sendiri; parameter callback bukan bukti
   bahwa premium sudah aktif. Jika callback gagal, pengguna bisa kembali
   manual ke APK dan mengecek status permintaannya.

Login web saja tidak cukup untuk memilih akun APK tujuan sembarang. Tujuan
harus berasal dari permintaan yang dibuat oleh sesi APK terautentikasi, dan
halaman web harus meminta persetujuan pemilik akun sumber. Kecocokan email
yang dikirim client tidak boleh menjadi bukti kepemilikan kedua akun.

### Sumber data dan konsistensi

Rekomendasi: simpan identitas akun yang dihubungkan, hak premium dan catatan
transfer di PostgreSQL VPS, diakses melalui API. Web dan APK membaca status
dari sumber yang sama. Dengan demikian pemindahan hak dan pencatatan transfer
bisa dilakukan dalam satu transaksi. Paket komik/API konten tetap terpisah.

Saat web masih menyimpan premium di Supabase dan APK menyimpannya di database
lain, perubahan keduanya tidak dapat dijamin atomik oleh satu transaksi lokal.
Jangan langsung menyalin tanggal ke APK lalu menghapus premium web tanpa
pencatatan. Diperlukan permintaan transfer persisten, pemrosesan yang aman
diulang, status pending/completed/failed, serta rekonsiliasi saat salah satu
sistem gagal. Pilihan yang lebih sederhana adalah memusatkan hak premium
terlebih dahulu sebelum mengaktifkan pemindahan otomatis.

Catatan minimal: ID transfer, akun web sumber, akun APK tujuan, jenis operasi,
hak premium asal, tanggal kedaluwarsa yang ditransfer, batas waktu permintaan,
status, waktu persetujuan dan waktu selesai. Transfer tidak boleh menggunakan
kembali hak premium asal yang sudah dipindahkan. Pembatalan atau pencabutan
premium juga harus terlihat pada sumber status bersama.

Skenario verifikasi sebelum rilis: login web ke akun berbeda, link kedaluwarsa,
link dipakai ulang, klik konfirmasi ganda, dua transfer bersamaan dari sumber
yang sama, premium habis saat proses berjalan, akun APK sudah premium,
gangguan jaringan saat konfirmasi, dan kembali ke APK tanpa callback.

Bagian ini merupakan rancangan tambahan, belum implementasi fitur transfer.

## Notifikasi aplikasi menggunakan PostgreSQL VPS

Notifikasi aplikasi juga direncanakan memakai PostgreSQL yang sama di VPS,
melalui API backend. Halaman Notification Center dan badge unread APK tetap
digunakan, dengan penyesuaian bertahap pada service pengambilan datanya.

Temuan dari kode APK saat ini:

- `NotificationService` menggabungkan pesan bawaan, lima bookmark pertama,
  dan pengumuman yang dicoba diambil dari Supabase.
- Pesan bookmark menyebut chapter terbaru tanpa memeriksa apakah ada chapter
  baru. Ini belum merupakan deteksi update chapter yang sebenarnya.
- Waktu pesan bawaan dibuat ulang relatif terhadap waktu sekarang, sehingga
  urutan pesan tidak mencerminkan waktu publikasi yang tetap.
- Status dibaca disimpan di SharedPreferences perangkat, belum dipisahkan
  menurut akun dan belum tersinkron antarperangkat.
- Notification Center sudah memiliki tab Semua, Update Komik, Pengumuman,
  tombol tandai semua dibaca, dan navigasi ke detail komik.

Rencana perubahan:

1. Simpan pengumuman admin, notifikasi pribadi, waktu publikasi tetap, serta
   status dibaca per akun di PostgreSQL. Pengumuman umum cukup disimpan sekali
   dengan catatan baca per akun, tidak perlu menyalin seluruh isi ke setiap user.
2. API menyediakan daftar dengan pagination, jumlah unread, tandai satu/semua
   dibaca, dan target navigasi yang divalidasi. Server menentukan penerima
   berdasarkan sesi login, bukan user ID bebas dari APK.
3. Notifikasi pribadi mencakup hasil approve/reject premium, hasil transfer
   atau penghubungan premium, dan tanggapan bug report. Pengumuman mencakup
   maintenance, pembaruan aplikasi, serta informasi layanan.
4. Untuk update chapter, buat langganan berdasarkan komik dan sumber, lalu
   worker memeriksa update dengan interval terukur dan memakai cache existing.
   Kirim hanya jika chapter baru benar-benar terdeteksi. Saat pertama mengikuti
   komik, catat chapter terakhir sebagai baseline. Identitas event harus unik
   agar satu chapter tidak menghasilkan notifikasi berulang.
5. Akun login menyinkron status dibaca melalui API. Tamu tetap bisa menerima
   pengumuman umum dan menyimpan status baca lokal. Cache lokal dipisahkan
   menurut akun agar pergantian akun tidak membawa status baca user sebelumnya.
6. Refresh saat halaman dibuka, pull-to-refresh, dan aplikasi kembali aktif.
   Gunakan cache saat offline, batasi refresh berulang, serta sediakan pesan
   gagal dan retry agar loading tidak terus berjalan saat request gagal.

PostgreSQL menyimpan inbox notifikasi, tetapi tidak mengirim push ke perangkat
sendiri. Tahap pertama adalah notifikasi di dalam APK. Push saat APK tertutup
menjadi tahap terpisah: tentukan layanan pengiriman, izin pengguna, token
perangkat, dan worker pengiriman. Status premium tetap sah meskipun push gagal.
Notifikasi bisnis dicatat bersama perubahan bisnis dalam transaksi yang sama;
pengiriman push, jika ditambahkan, dilakukan setelah commit dan aman diulang.

Data minimal: pengumuman, notifikasi per penerima, catatan baca, langganan
komik, dan identitas event chapter. Tentukan retensi serta indeks sesuai pola
daftar/unread dan uji query sebelum menaikkan volume. Skema sosial web existing
boleh digunakan ulang setelah kontrak akun, penerima dan kategori disepakati;
notifikasi pribadi web tidak otomatis dibuka ke semua akun APK.

## Pengembangan dashboard admin APK yang sudah ada

Gunakan `lib/pages/admin/admin_page.dart` sebagai dashboard utama. Saat ini
sudah ada Overview, All Users, Premium Users, Admin Users, Bug Reports,
statistik pengguna, serta pengelolaan premium. Rencana ini memperluas dashboard
existing secara bertahap, dengan gaya dan navigasi yang konsisten.

Tambahan menu/section yang direncanakan:

| Bagian | Penambahan |
| --- | --- |
| Overview | Jumlah request premium menunggu review dan ringkasan pengumuman aktif |
| Request Premium | Daftar pending, lihat bukti privat, paket/nominal, approve/reject, alasan keputusan, dan riwayat |
| Transfer Premium | Riwayat sumber/tujuan, status proses, dan detail masalah untuk rekonsiliasi |
| Pengumuman | Buat draft, preview, terbitkan, edit, arsipkan; pilih penerima umum atau kelompok yang didukung |
| Notifikasi | Riwayat event, pencarian penerima, dan status pengiriman bila push sudah tersedia |
| Konfigurasi Aplikasi | Kelola versi minimum/terbaru, URL update, dan pesan force update melalui API |

Pemeriksaan mutasi QRIS tetap dilakukan admin sebelum approve. Setiap aksi
admin diperiksa oleh server, dicatat dalam audit, dan dibatasi sesuai role.
Menyembunyikan tombol di APK saja tidak cukup untuk membatasi akses. Key admin
database atau Supabase service role tetap berada di server.

Dashboard APK menggunakan API bisnis yang sama dengan dashboard web jika
keduanya dipakai untuk review. Satu keputusan berlaku di keduanya; refresh
menampilkan status terbaru dan aksi ulang atas request selesai ditolak secara
konsisten. Hindari dua antrean persetujuan dengan sumber status berbeda.

Widget, model dan service tambahan dibuat modular mengikuti struktur project,
agar file dashboard existing tidak terus membesar. Modul pengguna, statistik,
bug report dan pengelolaan premium existing tetap dipertahankan selama migrasi.
Konfigurasi force update memerlukan preview perubahan sebelum disimpan untuk
mengurangi kesalahan yang memblokir versi aplikasi yang masih didukung.

Verifikasi: pemisahan notifikasi antar akun, status baca antarperangkat, akses
tamu, pagination, event chapter ganda, offline/retry, akses admin tanpa role,
dua admin memproses request bersamaan, serta semua tab dashboard lama.
Bagian ini merupakan rancangan awal; implementasi tahap pertama dijelaskan
pada bagian Status implementasi di atas.

## Urutan migrasi

1. Tetapkan akun bersama atau terpisah untuk web dan Flutter, paket/harga,
   aset QRIS, serta tempat admin mereview request. Tentukan juga apakah
   premium web dipindahkan ke APK atau dihubungkan untuk berlaku di keduanya.
2. Siapkan backup off-server dan uji restore; review penggunaan disk VPS.
3. Buat API dan skema terisolasi, mulai dari config aplikasi, pengumuman/inbox
   notifikasi, dan premium manual. Tambahkan pengelolaannya pada dashboard
   admin APK existing, lalu alur transfer/penghubungan premium setelah sumber
   hak premium terpusat siap.
   Pada tahap awal Supabase Auth boleh dipertahankan; data bisnis berada di VPS.
   Tahap ini mengurangi ketergantungan, belum menghapusnya sepenuhnya.
4. Pindahkan profil, komentar, statistik/XP, ranking dan library bertahap.
   Tambahkan deteksi chapter baru dan push sebagai tahap lanjutan notifikasi.
   Setiap kelompok data memiliki satu sumber kebenaran, validasi
   hasil import, dan jalur rollback sebelum cutover.
5. Jika ingin bebas Supabase sepenuhnya, migrasikan login dan sesi secara
   terpisah: verifikasi Google di server, simpan mapping provider/subject,
   keluarkan sesi sendiri, dan tangani refresh/revoke serta akun lama.
   Jangan menggabungkan akun hanya berdasarkan email yang dikirim client.

Belum ada benchmark beban tulis, verifikasi seluruh backup, audit menyeluruh
backend web, atau uji pembayaran live. Kapasitas pengguna tidak dapat dijamin
dari ukuran RAM saja.

## Referensi

- https://www.sqlite.org/whentouse.html
- https://www.postgresql.org/docs/current/backup.html
- https://www.postgresql.org/docs/current/runtime-config-resource.html
