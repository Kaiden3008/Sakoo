# Sakoo

Jurnal keuangan offline untuk iPhone dengan navigasi SwiftUI, autentikasi biometrik melalui Keychain dan antarmuka jurnal WebKit yang dibundel secara lokal. Mendukung iOS 16 ke atas dan Liquid Glass pada iOS 26 ke atas.

## Unduh

Buka **Releases → Latest** lalu pilih **Sakoo-v*.ipa**. File belum ditandatangani. Gunakan Sideloadly di Windows dengan akun Apple sendiri. Akun gratis biasanya perlu menandatangani ulang setiap tujuh hari. Verifikasi SHA-256 dengan `Get-FileHash .\Sakoo-v*.ipa` dan bandingkan dengan SHA256SUMS.txt.

## Data

Simpan cadangan terenkripsi sebelum instalasi. Versi publik memakai ID aplikasi baru sehingga data dari instalasi lama atau Safari perlu dipulihkan lewat file cadangan. Jangan menghapus instalasi lama sebelum memastikan isi jurnal baru lengkap. Aktifkan kunci aplikasi untuk mengenkripsi jurnal lokal. Simpan kode pemulihan secara terpisah.

## Build

Jalankan `bash ios/build.sh` di macOS dengan Xcode 26 atau lebih baru. Folder ios/Web menyertakan aset dan bundle JavaScript siap pakai. Lisensi dependensi ada di ios/Web/licenses.txt.

Push perubahan di ios/ atau workflow ke main untuk membuat rilis otomatis. Alternatifnya pilih Actions → Sakoo IPA → Run workflow. Gunakan [rilis terbaru](https://github.com/Kaiden3008/Sakoo/releases/latest) dan cocokkan versi di nama file dengan nomor di bawah logo Sakoo.

## Google dan Drive

[Setup OAuth iOS, backup otomatis, dan pemulihan dari Windows](GOOGLE.md).
