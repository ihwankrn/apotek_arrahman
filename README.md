# Apotek Arrahmanfarma

<div align="center">

```
╔══════════════════════════════════════════╗
║        APOTEK ARRAHMANFARMA              ║
║     Sistem Manajemen Apotek Modern       ║
╚══════════════════════════════════════════╝
```

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![NestJS](https://img.shields.io/badge/NestJS-10.x-E0234E?logo=nestjs)](https://nestjs.com)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.x-3178C6?logo=typescript)](https://typescriptlang.org)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15+-336791?logo=postgresql)](https://postgresql.org)
[![Prisma](https://img.shields.io/badge/Prisma-5.x-2D3748?logo=prisma)](https://prisma.io)

</div>

---

## 📋 Deskripsi

Sistem manajemen apotek berbasis desktop Windows dan mobile Android untuk **Apotek Arrahmanfarma**. Dibangun dengan Flutter, NestJS, PostgreSQL, dan Prisma ORM.

> **Status**: Phase 0 — Foundation ✅

---

## 🏗️ Struktur Proyek

```
Apotek/
├── apps/
│   ├── desktop/          # Flutter Windows Desktop
│   │   ├── lib/
│   │   │   ├── core/
│   │   │   │   └── theme/   # AppTheme, AppColors
│   │   │   ├── features/
│   │   │   │   └── splash/  # SplashScreen, HomeScreen
│   │   │   └── main.dart
│   │   ├── windows/      # Windows platform files
│   │   └── android/      # Android platform files
│   │
│   └── owner_mobile/     # Flutter Android (Owner App)
│       ├── lib/
│       │   └── main.dart  # Splash + Home screen
│       └── android/
│
├── backend/              # NestJS + Prisma
│   ├── src/
│   │   ├── health/       # Health check endpoint
│   │   ├── app.module.ts
│   │   ├── app.controller.ts
│   │   ├── app.service.ts
│   │   └── main.ts
│   ├── prisma/
│   │   └── schema.prisma # Database schema
│   ├── test/             # E2E tests
│   ├── .env.example      # Template environment variables
│   └── package.json
│
└── docs/                 # Dokumentasi
    └── ARCHITECTURE.md
```

---

## 🚀 Memulai

### Prasyarat

| Tools | Versi Minimum |
|-------|--------------|
| Flutter | 3.16+ |
| Dart | 3.0+ |
| Node.js | 20+ |
| npm | 10+ |
| PostgreSQL | 15+ |

### 1. Clone & Setup

```bash
git clone <repo-url>
cd Apotek
```

### 2. Backend Setup

```bash
cd backend

# Salin environment variables
cp .env.example .env
# Edit .env — isi DATABASE_URL dengan kredensial PostgreSQL Anda

# Install dependencies
npm install

# Generate Prisma client
npm run prisma:generate

# (Opsional) Jalankan migrasi database
# npm run prisma:migrate

# Jalankan backend (development)
npm run start:dev
```

Backend akan berjalan di: **http://localhost:3000**

### 3. Flutter Desktop Setup

```bash
cd apps/desktop

# Install dependencies
flutter pub get

# Jalankan di Windows
flutter run -d windows

# Jalankan versi Web dengan origin yang sudah diizinkan CORS
flutter run -d chrome --web-port=5000
```

### 4. Flutter Mobile Setup

```bash
cd apps/owner_mobile

# Install dependencies
flutter pub get

# Jalankan di emulator/device Android
flutter run
```

---

## ⚡ Perintah Utama

### Backend

| Perintah | Keterangan |
|----------|-----------|
| `npm run start:dev` | Development mode (hot reload) |
| `npm run build` | Build production |
| `npm run start:prod` | Production mode |
| `npm run test` | Unit tests |
| `npm run test:e2e` | End-to-end tests |
| `npm run test:cov` | Test coverage |
| `npm run lint` | Lint & fix |
| `npm run format` | Format code |
| `npm run prisma:generate` | Generate Prisma client |
| `npm run prisma:migrate` | Jalankan migrasi database |
| `npm run prisma:studio` | Buka Prisma Studio |

### Flutter Desktop

| Perintah | Keterangan |
|----------|-----------|
| `flutter run -d windows` | Jalankan di Windows |
| `flutter build windows` | Build Windows release |
| `flutter test` | Jalankan tests |
| `flutter analyze` | Analisis kode |

### Flutter Mobile

| Perintah | Keterangan |
|----------|-----------|
| `flutter run` | Jalankan di Android |
| `flutter build apk` | Build APK |
| `flutter build appbundle` | Build App Bundle |
| `flutter test` | Jalankan tests |

---

## 🏥 API Endpoints

### Health Check

```
GET /api/v1/health        → Terminus health check (memory)
GET /api/v1/health/ping   → Simple ping response
```

**Contoh response `/api/v1/health/ping`:**
```json
{
  "status": "ok",
  "app": "Apotek Arrahmanfarma API",
  "timestamp": "2026-11-23T14:00:00.000Z",
  "uptime": 42.5
}
```

---

## 🔐 Environment Variables

Lihat [`backend/.env.example`](./backend/.env.example) untuk daftar lengkap.

| Variable | Keterangan | Default |
|----------|-----------|---------|
| `NODE_ENV` | Environment | `development` |
| `PORT` | Port server | `3000` |
| `API_PREFIX` | URL prefix | `api/v1` |
| `DATABASE_URL` | PostgreSQL connection string | — |
| `CORS_ORIGINS` | Daftar origin frontend yang diizinkan, dipisahkan koma | Lihat `backend/.env.example` |

> ⚠️ **JANGAN PERNAH** commit file `.env` ke repository!

---

## 🛠️ Teknologi

| Layer | Teknologi |
|-------|-----------|
| Desktop App | Flutter + Riverpod + Windows |
| Mobile App | Flutter + Riverpod + Android |
| Backend | NestJS + TypeScript |
| Database | PostgreSQL |
| ORM | Prisma |
| Local Storage | SQLite (offline support) |
| API | REST |
| Styling | Material Design 3, biru-putih + teal |

---

## 📌 Roadmap

- [x] **Phase 0** — Project Foundation
- [ ] **Phase 1** — Manajemen Obat & Stok
- [ ] **Phase 2** — Transaksi & Point of Sale
- [ ] **Phase 3** — Laporan & Analitik
- [ ] **Phase 4** — Sinkronisasi Offline/Online
- [ ] **Phase 5** — Notifikasi & Alert

---

## 📄 Lisensi

Proprietary — © 2026 Apotek Arrahmanfarma. All rights reserved.
