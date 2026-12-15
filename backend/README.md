# Backend APK Ryukomik

Node.js 22+ dan PostgreSQL, tanpa mengganti backend komik/web existing.

## Development

Salin `.env.example` ke `.env`, isi konfigurasi privat, lalu jalankan:

```sh
npm ci
npm run migrate
npm start
```

Tes unit: `npm test`. Tes PostgreSQL memerlukan database terpisah bernama
`ryukomik_app_review`; baca `test/postgres.test.mjs` untuk variabel konfigurasi.
Jangan arahkan tes ke database produksi.

## Deployment aktif

- Direktori VPS: `/home/ryukomik/ryukomik-app-api`.
- PM2: `ryukomik-app-api`, bind `127.0.0.1:3088`.
- Nginx: `/api/app/v1/` pada `https://ryukomik.my.id`.
- Database: `ryukomik_app`, schema `app_private`.
- Flutter memerlukan `--dart-define=APP_BACKEND_URL=https://ryukomik.my.id/api/app/v1`.

Jangan commit `.env`, bukti pembayaran atau dump database. Kunci service web
hanya digunakan di server; token pengguna diverifikasi lewat Supabase Auth.

## Backup dan operasi

Cron tersimpan dengan marker `RYUKOMIK_APP_API_BEGIN/END`, tanpa menghapus job lama.
Worker chapter setiap 5 menit, backup harian, maintenance harian. Jam cron
mengikuti timezone VPS. Backup berada di `/home/ryukomik/backups/ryukomik-app`.
Pantau kapasitas disk dan pindahkan backup ke penyimpanan luar VPS berkala.
Retensi backup belum diotomatisasi. Bukti pembayaran yang sudah direview
dibersihkan setelah 90 hari; bukti pending dipertahankan.

Restore diuji menggunakan `pg_restore` ke database review terpisah. Untuk
recovery, hentikan API/worker terlebih dahulu, simpan backup sebelum restore,
restore ke database baru, verifikasi config/paket/data dan baru alihkan koneksi.
Jangan gunakan opsi `--clean` ke database produksi tanpa prosedur recovery.

## Rollback integrasi

Build Flutter tanpa define backend untuk kembali ke jalur lama. Data premium
baru tetap ada di PostgreSQL tetapi jalur lama tidak membacanya.
Backup nginx sebelum penambahan proxy:
`/home/ryukomik/deploy-backups/ryukomik-app-20261001T121614Z/nginx.original`.
Hapus hanya location proxy API yang ditambahkan, jalankan `nginx -t` sebelum
reload, hentikan hanya PM2 `ryukomik-app-api`, dan hapus hanya blok cron aplikasi.
Review perubahan nginx berikutnya sebelum memakai seluruh file backup.

Pengujian nyata login, kirim bukti dan review admin tetap diperlukan sebelum
pengumuman peluncuran. Migrasi ini belum memindahkan Auth/profil/komentar/XP.
