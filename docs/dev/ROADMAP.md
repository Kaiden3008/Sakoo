# Prioritas pengembangan

## Sebelum rilis berikutnya

1. Lengkapi pengujian iOS 16–18 dan alur setelah layar awal pada iOS 26. Catat versi, perangkat dan tema. Ulangi skenario Transfer di WKWebView dengan keyboard iOS terbuka dan tertutup. Periksa area aman, fokus catatan dan tombol Simpan. Lihat [hasil Chromium](PROJECT_STATUS.md).
2. Uji pemasangan pembaruan di atas Build 12 pada iPhone uji dengan jurnal sintetis. Periksa PIN, pembatalan Face ID, kode pemulihan dan PIN pengganti. Verifikasi Google OAuth, token dan backup setelah jaringan pulih. Pulihkan arsip terenkripsi dari Build 12 dan bandingkan saldo serta jumlah transaksi dengan jurnal sumber. Pisahkan saldo awal dalam pencatatan hasil.
3. Ukur waktu buka jurnal, latensi pencarian dan memori puncak dengan 10.000 dan 50.000 transaksi di iPhone kecil. Pengukuran mesin jurnal di Chromium belum mencakup UI atau memori perangkat.

## Setelah stabil

- Identifikasi asal modul pembentuk bundle dan metode build yang dapat diulang sebelum mengubah struktur frontend. Pertahankan aset yang sekarang sampai kesetaraan teruji.
- Android menunggu keputusan terpisah. Mulai dari uji kompatibilitas data dan izin platform bila disetujui.
