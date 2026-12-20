# Panduan Deployment Produksi — Apotek Arrahmanfarma

Panduan ini mencakup deployment **Backend NestJS + PostgreSQL**, reverse proxy **HTTPS (Nginx)**, backup database otomatis, serta build rilis **Desktop Web** dan **Owner Mobile Android**.

---

## 1. Persiapan Keamanan Environment

1. Salin `backend/.env.production.example` menjadi `backend/.env` di server produksi.
2. Buat `JWT_SECRET` acak minimal 32 karakter:
   ```bash
   node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
   ```
3. Isi variabel wajib berikut di `backend/.env`:
   - `NODE_ENV=production`
   - `DATABASE_URL` (PostgreSQL produksi dengan password kuat)
   - `JWT_SECRET` (wajib ≥32 karakter, **bukan** nilai default dev)
   - `CORS_ORIGINS` (hanya origin HTTPS aplikasi klien, dipisah koma)
4. **Jangan pernah** commit file `backend/.env` ke Git.

> Backend akan **otomatis gagal start** di `NODE_ENV=production` jika `JWT_SECRET` lemah/kosong atau `CORS_ORIGINS` kosong.

---

## 2. Deploy Backend & PostgreSQL

### Opsi A — Docker Compose (Direkomendasikan)

Dari root repo di server:

```bash
export POSTGRES_DB=apotek_arrahmanfarma
export POSTGRES_USER=apotek_user
export POSTGRES_PASSWORD="GANTI_DENGAN_PASSWORD_KUAT"

docker compose -f docker-compose.prod.yml up -d --build
```

Yang terjadi otomatis:
- PostgreSQL 16 berjalan dengan volume persisten `postgres_data`.
- Container `backend` menunggu PostgreSQL sehat, lalu menjalankan `npx prisma migrate deploy && node dist/main`.
- Port `3000` hanya di-bind ke `127.0.0.1:3000` (akses publik wajib lewat Nginx HTTPS).

Cek kesehatan server:
```bash
curl http://127.0.0.1:3000/api/v1/health/ping
```

### Opsi B — VPS / Bare-metal dengan PM2

```bash
cd backend
npm ci
npx prisma generate
npx prisma migrate deploy
npm run build
pm2 start dist/main.js --name apotek-backend
pm2 save
pm2 startup
```

*(Jalankan `npm run prisma:seed` **hanya sekali** pada database baru jika ingin akun awal, lalu **segera ganti password default** melalui menu Pengguna.)*

---

## 3. Reverse Proxy Nginx + HTTPS

Wajib menggunakan **HTTPS** karena release build **Owner Mobile** menolak `http://`.

Contoh konfigurasi `/etc/nginx/sites-available/apotek`:

```nginx
server {
    listen 80;
    server_name api.apotek-anda.com;

    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

Aktifkan SSL gratis dengan Certbot:
```bash
sudo certbot --nginx -d api.apotek-anda.com
```

---

## 4. Backup & Uji Restore PostgreSQL

Script sudah tersedia:
- **Linux / VPS:** `backend/scripts/backup-postgres.sh` (simpan `.sql.gz`, retensi default 14 hari).
- **Windows:** `backend/scripts/backup-postgres.ps1` (simpan `.sql`, retensi default 14 hari).

Contoh cron harian jam `02:00` di Linux:
```cron
0 2 * * * DATABASE_URL="postgresql://USER:PASS@HOST:5432/apotek_arrahmanfarma" /opt/apotek/backend/scripts/backup-postgres.sh >> /var/log/apotek-backup.log 2>&1
```

**Uji restore berkala** ke database staging terpisah:
```bash
gunzip -c apotek_YYYYMMDD_HHMMSS.sql.gz | psql "$STAGING_DATABASE_URL"
```

---

## 5. Build & Distribusi Aplikasi Klien

### Desktop / Kasir (Web App — tanpa Visual Studio)
```powershell
cd apps\desktop
flutter build web --release --dart-define=API_BASE_URL=https://api.apotek-anda.com/api/v1
```
Deploy isi folder `apps/desktop/build/web/` ke Nginx/hosting HTTPS (sesuai origin di `CORS_ORIGINS`).

### Desktop Native Windows (Opsional — perlu Visual Studio C++)
```powershell
cd apps\desktop
flutter build windows --release --dart-define=API_BASE_URL=https://api.apotek-anda.com/api/v1
```

### Owner Mobile (Android APK Release)
```powershell
cd apps\owner_mobile
flutter build apk --release --dart-define=API_BASE_URL=https://api.apotek-anda.com/api/v1
```
File APK tersedia di `apps/owner_mobile/build/app/outputs/flutter-apk/app-release.apk`.

---

## 6. Checklist Go-Live Akhir (UAT)
- [ ] Ganti semua password akun default (`owner`, `kasir`, `gudang`) atau nonaktifkan akun demo.
- [ ] Isi identitas apotek di menu **Pengaturan** (nama, alamat, telepon, footer struk).
- [ ] Uji cetak **printer thermal 58mm/80mm** dan **scanner barcode USB** di komputer kasir.
- [ ] Uji alur penuh: Pembelian → Terima PO → Stok → Batch/ED → POS → Cetak Struk → Void → Audit Log → Laporan Desktop & Owner Mobile.
- [ ] Pastikan backup harian berjalan dan restore pernah diuji minimal 1 kali.
