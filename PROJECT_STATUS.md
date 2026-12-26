# Status Sakoo

**Baseline publik** — [v1.2.2 Build 12.1](https://github.com/Kaiden3008/Sakoo/releases/tag/v1.2.2-build.12.1), commit `62524d9`, label aplikasi `v1.2.2 (12)`, Bundle ID bawaan `app.sakoo.journal`. Perubahan pemeliharaan setelahnya belum masuk IPA publik. Lihat [CHANGELOG](CHANGELOG.md).

**Cakupan** — Jurnal iPhone, ekspor, tur, kunci aplikasi, login Google dan backup opsional tersedia. Situs GitHub Pages berasal dari main, folder docs. Belum ada aplikasi Android di repo. Tidak ada migrasi database atau perubahan desain pada pemeliharaan ini.

## Bukti pengujian

### Pemeriksaan ulang iOS 18.6

[Run 51989111189](https://github.com/Kaiden3008/Sakoo/actions/runs/51989111189) pada `4688c72` lulus untuk iPhone 16 Pro Max terang dan gelap. Pilih workflow **Sakoo Simulator** dengan opsi `transfer18` untuk mengulang kedua tema pada macOS 15. Opsi ini memerlukan runtime 18.6. Pengujian biasa tetap memakai matriks penuh.

- Di kedua tema, tinggi area terlihat berubah dari 956 menjadi 566 pt lalu kembali 956 pt. Saat catatan fokus, offset 0 pt, batas atas dialog 72 pt dengan inset 62 pt dan bawah Simpan 532 pt. Posisi tombol, titik tengah melalui `elementFromPoint`, fokus dan visibilitas catatan lulus. Setelah fokus dilepas, bawah Simpan kembali 922 pt.
- Pergeseran 28 pt pada run terdahulu tidak muncul kembali. Kontrol sintetis Chromium dengan offset 28 pt memicu kegagalan batas atas secara terpisah dari titik sentuh Simpan. Penyebab pergeseran di perangkat simulasi belum diketahui. Ini satu uji ulang terarah, bukan hasil baru untuk seluruh matriks.
- [Artefak simulator](https://github.com/Kaiden3008/Sakoo/actions/runs/51989111189/artifacts/17927629594) memuat tangkapan layar saat fokus dan setelah fokus dilepas (retensi tujuh hari). Unduhan terhalang di lingkungan ini sehingga tinjauan visual masih tertunda. Kode aplikasi tetap sama.

### Simulator Transfer pada basis `768dd2e`

[GitHub Actions 51979186314](https://github.com/Kaiden3008/Sakoo/actions/runs/51979186314) menguji `76a3b9a` dengan `[verify-only]`. **11 dari 12 kombinasi lulus. Run gagal** karena satu kasus di macOS 15. Job macOS 15 diulang setelah pembatalan akibat kapasitas runner. Intel lulus pada percobaan pertama run ini.

| iOS | Simulator | Terang | Gelap |
|---|---|---|---|
| 18.6 | iPhone SE generasi ketiga | Lulus | Lulus |
| 18.6 | iPhone 16 Pro Max | Lulus | Gagal saat fokus |
| 26.2 | iPhone SE generasi ketiga | Lulus | Lulus |
| 26.2 | iPhone 17 Pro Max | Lulus | Lulus |
| 26.5 | iPhone 17e | Lulus | Lulus |
| 26.5 | iPhone 17 Pro Max | Lulus | Lulus |

- Skrip menyisipkan pemeriksaan hanya di salinan simulator. Alur dari layar awal memakai Tamu Rp0, Transfer, detail dan fokus catatan. WKWebView memeriksa tema, lebar, batas dialog, posisi kolom serta tombol Simpan dan elemen di titik tengahnya. Keyboard terdeteksi dari penyusutan viewport lebih dari 100 poin terhadap jendela. Tes melepas fokus dan memeriksa pemulihan tinggi pada kasus yang lulus. Tidak ada transaksi yang disimpan.
- [Log macOS 15](https://github.com/Kaiden3008/Sakoo/actions/runs/51979186314/job/160722012931) mencatat pada iPhone 16 Pro Max gelap, sebelum fokus posisi atas dialog 72 pt. Saat fokus, tinggi viewport 566 pt, offset atas 28 pt, posisi atas dialog 44 pt dan bawah Simpan 504 pt. Pemeriksaan gabungan gagal di langkah 5 setelah dua percobaan ulang. Periksa koordinat WKWebView dan tampilan aktual sebelum menyimpulkan ada cacat UI. Visibilitas Simpan dan kondisi setelah keyboard ditutup belum terkonfirmasi untuk kasus ini.
- iOS 16 dan 17 tidak tersedia pada kedua runner. Belum ada pemeriksaan visual manual, ketukan fisik, penilaian Liquid Glass atau validasi perangkat nyata. Dua run pendahuluan [pertama](https://github.com/Kaiden3008/Sakoo/actions/runs/51973368017) dan [kedua](https://github.com/Kaiden3008/Sakoo/actions/runs/51976109928) memakai pengukuran keyboard yang kemudian dikoreksi. Hasilnya tidak dihitung dalam tabel.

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
- Baca [ROADMAP](ROADMAP.md) sebelum menentukan prioritas. Untuk pekerjaan rilis ikuti [AGENTS](AGENTS.md) dan [README](README.md).
