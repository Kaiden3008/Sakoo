# Status Sakoo

**Baseline publik** — [v1.2.2 Build 12.1](https://github.com/Kaiden3008/Sakoo/releases/tag/v1.2.2-build.12.1), commit `62524d9`, label aplikasi `v1.2.2 (12)`, Bundle ID bawaan `app.sakoo.journal`. Perubahan pemeliharaan setelahnya belum masuk IPA publik. Lihat [CHANGELOG](../../CHANGELOG.md).

**Cakupan** — Jurnal iPhone, ekspor, tur, kunci aplikasi, login Google dan backup opsional tersedia. Situs GitHub Pages berasal dari main, folder docs. Belum ada aplikasi Android di repo. Tidak ada migrasi database atau perubahan desain pada pemeliharaan ini.

## Bukti pengujian

- Penataan dokumentasi di `docs/dev/` — tautan Markdown lokal dan nama kedua workflow pada badge README telah diperiksa. Tes aplikasi tidak dijalankan untuk perubahan dokumentasi ini.

- Commit pemeliharaan `90190a7` — [CI macOS](https://github.com/Kaiden3008/Sakoo/actions/runs/51894476211) lulus untuk kompatibilitas arsip Swift/WebCrypto, kompilasi Swift, build dan verifikasi paket. Publikasi dilewati. GitHub Pages berhasil dibangun.
- [Simulator setelah pemeliharaan](https://github.com/Kaiden3008/Sakoo/actions/runs/51894476191) lulus untuk layar awal di iOS 26.2 (iPhone SE generasi ketiga, 17 Pro Max) dan iOS 26.5 (17e, 17 Pro Max), terang dan gelap. Pemeriksaan otomatis memeriksa tombol jurnal contoh dan lebar dokumen. iOS 16–18, alur penuh serta biometrik fisik belum diverifikasi.

- [Build 12](https://github.com/Kaiden3008/Sakoo/actions/runs/51569806111) berhasil. Pemeriksa paket yang diperbarui menerima IPA ini saat dibandingkan dengan kode pada commit asal dan menolak salinan uji berisi file tambahan.
- [Simulator Build 12](https://github.com/Kaiden3008/Sakoo/actions/runs/51569806102) tidak tuntas. Runner macOS 15 tidak tersedia, tes Intel melewati batas waktu. Hasil simulator versi sebelumnya tidak menjamin hasil untuk Build 12.
- Pemeliharaan setelah Build 12 — `python tests/run.py` lulus di Chromium untuk alur jurnal, 288 kombinasi tata letak, akun simulasi, jeda offline, backup dan 10.000 serta 50.000 transaksi. Pemeriksaan sintaks JS, Bash, Python dan parsing YAML lulus.
- Tes browser memakai data sintetis dan jembatan native tiruan. Matriks memeriksa lebar halaman serta kontrol di 18 rute × 8 ukuran × 2 tema. Tes volume memeriksa validasi, hitung saldo dan pemulihan arsip JSON. Tidak mengukur FPS, memori atau waktu respons iPhone.
- Lingkungan Linux tidak menyediakan Xcode. Tidak ada konfigurasi linter atau proyek TypeScript. Swift diperiksa melalui kompilasi di macOS.

### Pengujian pra-rilis pada basis `fc54620`

- Chromium Linux, data sintetis. Jalankan dari root dengan server lokal `python -m http.server 4971 --bind 127.0.0.1 --directory ios/Web`. Gunakan `python tests/iphone.py --upgrade` jika riwayat Build 12 tersedia, lalu `python tests/cloud.py` dan `python tests/volume.py`. Runner biasa tetap bisa dipakai tanpa riwayat Git.
- Form Transfer lulus pada 320×568, 375×812 dan 390×844 dalam tema terang dan gelap. Tes menyuntikkan inset dan mengecilkan visual viewport saat kolom catatan fokus. Batas atas dialog, kolom catatan, posisi dan titik sentuh tengah tombol Simpan diperiksa sebelum, selama dan sesudah simulasi keyboard.
- `--upgrade` lulus dengan IndexedDB yang sama. Tes memuat `cloud.js` Build 12 (satu-satunya file Web yang berubah), membuat jurnal dan kunci, lalu memuat versi kini. Pembatalan dan percobaan ulang biometrik tiruan diuji sebelum pergantian. PIN lama, pemulihan dengan kode, rotasi kode, PIN baru dan akses biometrik tiruan lulus setelahnya. Saldo Rp5.000.000 dan dua catatan termasuk saldo awal tetap terbaca. Lingkungan ini tidak memiliki Xcode. Pemasangan IPA, Keychain dan keyboard iOS belum diuji.
- Akun dan Drive tiruan lulus untuk login, izin, antrean offline, unggahan setelah tersambung, penolakan password salah, pemulihan dan logout. File unduhan tiruan berasal dari ekspor lokal terenkripsi WebCrypto. Arsip berisi saldo awal Rp0 dan satu pemasukan Rp12.000. Setelah penambahan Rp3.000, pemulihan mengembalikan Rp15.000 menjadi Rp12.000 dan tiga catatan menjadi dua, termasuk saldo awal. Hasil bertahan setelah muat ulang.
- Bundle jurnal dan penulis arsip Swift identik dengan Build 12 (`62524d9`). Tes ini memakai arsip sintetis yang baru dibuat. Arsip dari IPA lama dan OAuth Google sesungguhnya masih perlu diuji di iPhone.
- Satu pengukuran `volume.py` dalam milidetik, tanpa render UI. Pencarian nominal mencocokkan seluruh transaksi. Jumlah dan saldo sesudah pemulihan JSON sama dengan sumber, arsip yang diubah ditolak.

| Transaksi | Saldo | Validasi dan saldo | Pencarian | Pembuatan JSON | Pembacaan kembali |
|---|---:|---:|---:|---:|---:|
| 10.000 | −Rp10.000.000 | 554 | 35 | 145 | 539 |
| 50.000 | −Rp50.000.000 | 1.154 | 66 | 396 | 1.055 |

## Hal yang perlu diperhatikan

- Alur Google dan pencadangan pernah dicoba pemilik pada Build 11. Konfirmasi ulang pada perangkat setelah build baru, termasuk Bundle ID setelah signing, keadaan token, Face ID dan pemulihan. Jangan mengganti jurnal aktif untuk tes.
- Kode React tersedia sebagai bundle siap pakai. Perubahan manual rentan tertimpa. Hindari regenerasi tanpa sumber yang setara.
- Baca [ROADMAP](ROADMAP.md) sebelum menentukan prioritas. Untuk pekerjaan rilis ikuti [AGENTS](../../AGENTS.md) dan [README](../../README.md).
