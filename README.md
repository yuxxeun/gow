# Pendekin URL

URL shortener sederhana menggunakan **Go + Fiber + GORM + SQLite** dan frontend **React + ReScript + Vite**. Satu binary Go juga bisa menyajikan build frontend, sehingga aplikasi bisa dipakai langsung di `http://localhost:8000`.

## Prasyarat

- Go 1.24 atau lebih baru
- Node.js 22 atau lebih baru
- pnpm 12 (diset lewat `packageManager` di `web/package.json`; bisa aktifkan dengan `corepack enable`)

## Menjalankan aplikasi

### Cara cepat (disarankan)

```bash
# 1. build frontend
cd web
corepack enable
pnpm install
pnpm build

# 2. jalankan API + frontend
cd ../api
cp .env.example .env    # Windows: Copy-Item .env.example .env
go mod tidy
go run .
```

Buka <http://localhost:8000>. Database SQLite akan dibuat otomatis di `api/data/shortener.db`.

### Mode development (Vite + API terpisah)

```bash
# terminal 1
cd api
go run .

# terminal 2
cd web
pnpm dev
```

Buka <http://localhost:5173>. Vite menjalankan HMR dan mem-proxy `/api` serta `/s/` ke server Go di port 8000. `pnpm dev` adalah perintah untuk pengembangan; `pnpm serve` (alias `pnpm preview`) hanya menyajikan hasil `pnpm build` dan tidak menjalankan dev server.

## Frontend

Frontend memakai **React + ReScript + Vite 5** dengan **Tailwind CSS v4** melalui `@tailwindcss/vite` (tanpa `tailwind.config.js` / PostCSS). Tampilan memakai font self-hosted **Inter** dan **Space Grotesk** dengan gaya dasbor yang tenang dan profesional, serta komponen [JOYCO Hub](https://hub.joyco.studio/components) yang dipasang lewat registry `@joyco` (`Cluster`, `Filler`, `Button`, dan `ActionHint`). Binding ReScript ada di `web/src/Joyco.res`.

Di formulir, kolom **Teks kustom tautan** memetakan langsung ke `short_code`. Isi misalnya `laporan-2026` untuk mendapatkan `/laporan-2026`, atau kosongkan agar server membuat kode acak. Pratinjau di bawah kolom berubah saat Anda mengetik.

## Konfigurasi

Salin `api/.env.example` menjadi `api/.env` lalu ubah sesuai kebutuhan:

| Variabel | Default | Keterangan |
| --- | --- | --- |
| `APP_PORT` | `8000` | Port server Go |
| `DB_PATH` | `./data/shortener.db` | Lokasi file SQLite. Bisa `:memory:` untuk test. |
| `BASE_URL` | dari request | Prefix `short_url` pada response API, mis. `http://localhost:8000` |
| `WEB_DIST` | `../web/dist` | Folder build frontend yang disajikan Go |

## API

| Method | Endpoint | Fungsi |
| --- | --- | --- |
| `GET` | `/api/health` | Health check |
| `GET` | `/api/urls` | Daftar semua URL |
| `POST` | `/api/urls` | Buat URL pendek |
| `GET` | `/api/urls/:id` | Detail berdasarkan id atau kode |
| `PATCH` | `/api/urls/:id` | Update URL/catatan/kode |
| `DELETE` | `/api/urls/:id` | Hapus URL |
| `GET` | `/:code` | Redirect ke URL asli |
| `GET` | `/s/:code` | Redirect alternatif |

Contoh membuat tautan:

```bash
curl -X POST http://localhost:8000/api/urls \
  -H 'Content-Type: application/json' \
  -d '{"original_url":"https://go.dev","description":"Dokumentasi Go"}'
```

Contoh response:

```json
{
  "data": {
    "id": 1,
    "original_url": "https://go.dev",
    "short_code": "aB3xYz",
    "short_url": "http://localhost:8000/aB3xYz",
    "description": "Dokumentasi Go",
    "clicks": 0,
    "created_at": "2026-11-30T16:00:00+07:00"
  }
}
```

Kode pendek bisa ditentukan sendiri lewat field `short_code` (3-64 karakter: huruf, angka, `-`, `_`). Jika kosong, server membuat 6 karakter acak. Kode yang dipakai akan balik 409 Conflict.

Rute lama `/api/v1/url` tetap tersedia sebagai alias.

## Test

```bash
cd api && go test ./...
cd ../web && pnpm exec vitest run
```

## Docker

```bash
docker build -t pendekin-url .
docker run --rm -p 8000:8000 -v "%cd%/api/data:/app/data" pendekin-url
```

Pada PowerShell, volume bisa ditulis `-v "${PWD}\api\data:/app/data"`.
