# Kasir Doni Ponsel (Flutter v1.7.4)

Perbaikan **v1.7.4** untuk mengatasi error **"Aplikasi tidak diinstal karena paket tampaknya tidak valid"**:
- **Workflow GitHub Actions diperbarui**: Menambahkan izin `INTERNET`, mengatur nama aplikasi menjadi **`Kasir Doni Ponsel`**, serta menghasilkan APK Universal (`app-release.apk`) **dan** APK khusus per arsitektur HP (`app-arm64-v8a-release.apk` & `app-armeabi-v7a-release.apk`).
- **Tips instalasi di HP**:
  1. Download artifact ZIP langsung dari GitHub Actions (jangan dikirim ulang lewat WhatsApp agar file tidak rusak/terpotong).
  2. Ekstrak menggunakan aplikasi File Manager / ZArchiver.
  3. Coba instal **`app-arm64-v8a-release.apk`** terlebih dahulu (cocok untuk hampir semua HP Android modern). Jika HP lama (32-bit), gunakan `app-armeabi-v7a-release.apk`.
  4. Jika sebelumnya ada versi lama `kasir_doni_ponsel` terpasang di HP, **uninstall dulu** sebelum memasang yang baru.
