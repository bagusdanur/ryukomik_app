# AGENTS.md - RYUKOMIK_APP

## Project Identity

RYUKOMIK_APP adalah aplikasi baca komik berbasis Flutter.

Tujuan utama project:
- Aplikasi baca komik yang ringan, rapi, mobile-friendly, dan konsisten secara desain.
- Struktur kode modular agar mudah dirawat.
- Fitur yang sudah ada tidak boleh rusak saat refactor.

Project ini bukan project eksperimen redesign total. Semua perubahan harus bertahap, aman, dan tidak mengubah logic utama aplikasi kecuali diminta secara eksplisit.

---

## Main Rule

Jangan membuat perubahan besar tanpa alasan kuat.

Saat mengerjakan task:
1. Pertahankan fitur yang sudah ada.
2. Jangan hapus file penting.
3. Jangan ubah response model API jika tidak diminta.
4. Jangan ubah endpoint API jika tidak diminta.
5. Jangan redesign total UI jika task hanya meminta refactor struktur.
6. Jangan membuat arsitektur baru yang terlalu kompleks.
7. Jangan menambahkan package baru kecuali benar-benar diperlukan dan jelaskan alasannya.

---

## Current Tech Stack

Gunakan stack utama:
- Flutter
- Material 3
- Dart
- ThemeData global
- AppColors
- AppSizes
- API service existing
- Local storage jika diperlukan:
  - shared_preferences untuk setting kecil
  - Hive untuk history dan bookmark
  - flutter_secure_storage untuk token/login jika nanti ada login

Jangan ganti stack utama tanpa instruksi.

---

## Required Folder Structure

Gunakan struktur folder modular berikut:

```txt
lib/
├─ main.dart
├─ core/
│  ├─ constants/
│  │  ├─ app_sizes.dart
│  │  ├─ app_strings.dart
│  │  └─ app_assets.dart
│  ├─ theme/
│  │  ├─ app_colors.dart
│  │  ├─ app_theme.dart
│  │  ├─ app_text_theme.dart
│  │  └─ app_component_theme.dart
│  ├─ services/
│  │  └─ api_service.dart
│  ├─ storage/
│  │  ├─ history_storage.dart
│  │  └─ bookmark_storage.dart
│  └─ widgets/
│     ├─ app_cached_image.dart
│     ├─ app_navbar.dart
│     ├─ section_header.dart
│     ├─ app_scaffold.dart
│     ├─ app_empty_state.dart
│     └─ app_loading.dart
├─ models/
│  ├─ manga_model.dart
│  ├─ detail_model.dart
│  ├─ chapter_reader_model.dart
│  └─ search_model.dart
└─ pages/
   ├─ home/
   │  ├─ home_page.dart
   │  └─ widgets/
   ├─ terbaru/
   │  ├─ terbaru_page.dart
   │  └─ widgets/
   ├─ detail/
   │  ├─ detail_page.dart
   │  └─ widgets/
   ├─ chapter/
   │  ├─ chapter_page.dart
   │  └─ widgets/
   ├─ search/
   │  ├─ search_page.dart
   │  └─ widgets/
   ├─ history/
   │  ├─ history_page.dart
   │  └─ widgets/
   └─ bookmark/
      ├─ bookmark_page.dart
      └─ widgets/