# Prioritas pengembangan

## Sebelum rilis berikutnya

1. Selesaikan cakupan simulator yang masih kosong di [status](PROJECT_STATUS.md). Periksa hasil per perangkat dan tema. Pastikan area aman dan tombol Simpan tetap terlihat saat keyboard aktif.
2. Uji pembaruan dari Build 12 dengan jurnal sintetis di perangkat fisik. Periksa PIN, pembatalan biometrik, kode pemulihan, login Google dan backup setelah jaringan pulih. Bandingkan saldo serta jumlah transaksi sebelum dan sesudah pemulihan.
3. Pertahankan kompatibilitas arsip dan ukur waktu buka, pencarian serta penggunaan memori dengan jurnal besar di iPhone kecil. Hasil Chromium hanya acuan awal.

## Setelah stabil

- Identifikasi asal modul pembentuk bundle dan metode build yang dapat diulang sebelum mengubah struktur frontend. Pertahankan aset yang sekarang sampai kesetaraan teruji.
- Android menunggu keputusan terpisah. Mulai dari uji kompatibilitas data dan izin platform bila disetujui.
