# Arsitektur Sistem — Apotek Arrahmanfarma

## Diagram Arsitektur (Phase 0)

```
┌──────────────────────────────────────────────────────────────┐
│                    APOTEK ARRAHMANFARMA                       │
├─────────────────────────┬────────────────────────────────────┤
│  DESKTOP (Windows)      │  MOBILE (Android)                  │
│  Flutter + Riverpod     │  Flutter + Riverpod                │
│  SQLite (offline cache) │  Shared Preferences (session)      │
└────────────┬────────────┴──────────────┬─────────────────────┘
             │  REST API (HTTP/HTTPS)    │
             └──────────────┬────────────┘
                            │
              ┌─────────────▼──────────────┐
              │     BACKEND (NestJS)        │
              │     TypeScript + Prisma     │
              │                             │
              │  Modules:                   │
              │  ├── HealthModule           │
              │  ├── [AuthModule] *future   │
              │  ├── [ObatModule] *future   │
              │  └── [TransaksiModule] *fut │
              └─────────────┬──────────────┘
                            │  Prisma ORM
              ┌─────────────▼──────────────┐
              │        PostgreSQL           │
              │   apotek_arrahmanfarma DB   │
              └────────────────────────────┘
```

## Keputusan Arsitektur

### Monorepo
Semua komponen dalam satu repository untuk memudahkan:
- Berbagi tipe data dan kontrak API
- Atomic commits lintas komponen
- CI/CD terpusat

### Flutter + Riverpod
- State management reaktif dan scalable
- Code generation dengan riverpod_annotation
- Testable business logic

### NestJS
- Modular architecture (satu modul per domain bisnis)
- Built-in validation, transformation, dan exception filters
- Terminus untuk health monitoring

### Prisma
- Type-safe database access
- Migration-first schema management
- Prisma Studio untuk inspeksi data

### Offline Strategy (Desktop)
- SQLite sebagai local cache
- Sync saat koneksi tersedia
- Conflict resolution di Phase berikutnya

## Konvensi Penamaan

| Layer | Konvensi |
|-------|----------|
| Dart files | `snake_case.dart` |
| Dart classes | `PascalCase` |
| TypeScript files | `camelCase.ts` |
| TS classes/interfaces | `PascalCase` |
| Database tables | `snake_case` (via Prisma map) |
| API endpoints | `kebab-case` |
| Environment variables | `SCREAMING_SNAKE_CASE` |
