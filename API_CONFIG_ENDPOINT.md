# 📡 API Endpoint untuk Konfigurasi Dinamis

Dokumentasi endpoint API yang perlu kamu buat di backend Laravel kamu agar aplikasi mobile bisa mengambil konfigurasi secara dinamis.

---

## ✅ Endpoint Sudah Ready!

```
GET /api/config
```

**Response dari Backend:**
```json
{
  "success": true,
  "data": {
    "app_name": "Web Skola SMA5",
    "school_name": "SMA 5",
    "tagline": "Sistem Ujian Online",
    "location": "",
    "theme": {
      "primary": "#0d6efd",
      "secondary": "#6c757d",
      "background": "#ffffff",
      "surface": "#f8f9fa",
      "error": "#dc3545",
      "success": "#198754",
      "text_primary": "#212529",
      "text_secondary": "#6c757d"
    },
    "features": {
      "show_onboarding": true,
      "show_notifications": true,
      "enable_location_tracking": true
    },
    "version": "1.0.0",
    "maintenance_mode": false,
    "maintenance_message": ""
  }
}
```

---

## 📝 Penjelasan Field

### Informasi Aplikasi
| Field | Tipe | Deskripsi |
|-------|------|-----------|
| `app_name` | string | Nama aplikasi yang tampil di app bar |
| `school_name` | string | Nama sekolah |
| `tagline` | string | Tagline/slogan |
| `location` | string | Lokasi sekolah (bisa kosong) |

### Konfigurasi Tema (Warna)
| Field | Format | Deskripsi |
|-------|--------|-----------|
| `primary` | hex | Warna utama (buttons, app bar) |
| `secondary` | hex | Warna sekunder (aksen) |
| `background` | hex | Warna background utama |
| `surface` | hex | Warna surface/card |
| `error` | hex | Warna error |
| `success` | hex | Warna sukses |
| `text_primary` | hex | Warna teks utama |
| `text_secondary` | hex | Warna teks sekunder |

### Feature Flags
| Field | Tipe | Deskripsi |
|-------|------|-----------|
| `show_onboarding` | boolean | Tampilkan onboarding atau langsung ke login |
| `show_notifications` | boolean | Tampilkan tombol notifikasi |
| `enable_location_tracking` | boolean | Aktifkan tracking lokasi saat ujian |

### Lainnya
| Field | Tipe | Deskripsi |
|-------|------|-----------|
| `version` | string | Versi aplikasi |
| `maintenance_mode` | boolean | Mode maintenance - tampilkan pesan |
| `maintenance_message` | string | Pesan saat maintenance |

---

## 🔄 Cara Ubah Konfigurasi

### Lewat File .env
```env
# App Info
APP_NAME_MOBILE=Web Skola SMA5
SCHOOL_NAME=SMA 5 Morotai
APP_TAGLINE=Sistem Ujian Online
SCHOOL_LOCATION=Pulau Morotai, Maluku Utara
APP_VERSION=1.0.0

# Theme Colors (Dark Theme - Morotai)
THEME_PRIMARY=#0090C8
THEME_SECONDARY=#15BFEE
THEME_BACKGROUND=#020D18
THEME_SURFACE=#082D45
THEME_ERROR=#FF6B6B
THEME_SUCCESS=#3DDBA0
THEME_TEXT_PRIMARY=#F0FAFF
THEME_TEXT_SECONDARY=#7FBDD4

# Features
FEATURE_SHOW_ONBOARDING=true
FEATURE_SHOW_NOTIFICATIONS=true
FEATURE_LOCATION_TRACKING=true

# Maintenance
MAINTENANCE_MODE=false
MAINTENANCE_MESSAGE=System under maintenance
```

---

## ⚠️ Catatan Penting

1. **Cache di sisi mobile** - App akan cache config selama 1 jam
2. **Fallback** - Kalau API gagal, app akan pakai warna default (Morotai Theme)
3. **Versi** - Kalau ganti versi di backend, wajib force refresh dari app
4. **Maintenance** - Ketika `maintenance_mode: true`, app akan tampilkan pesan maintenance
5. **Warna Tema** - Saat ini backend kamu menggunakan tema light (#ffffff background). Kalau mau tetap pakai tema Morotai (dark), ubah warna di .env seperti contoh di atas.

---

**Last Updated:** Maret 2026

