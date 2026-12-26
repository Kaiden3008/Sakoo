# Panduan kerja Sakoo

## Mulai sesi

1. Pastikan repo GitHub yang aktif adalah `Kaiden3008/Sakoo`. Baca [status](docs/dev/PROJECT_STATUS.md), [arsitektur](docs/dev/ARCHITECTURE.md) dan jalankan `git status -sb`. Periksa selisih HEAD dengan main dan tag rilis. Pertahankan pekerjaan lokal.
2. Batasi perubahan sesuai permintaan. Laporkan risiko sebelum mengubah penyimpanan, autentikasi, signing, izin cloud atau alur publikasi. Jangan hapus branch, tag atau riwayat tanpa izin.
3. Gunakan data sintetis. Jangan commit kredensial, profil signing, isi jurnal, tangkapan layar pribadi, token atau berkas IPA. Pisahkan repo publik dari workspace lain.

## Batas teknis

- Pertahankan iOS 16, identitas aplikasi, tampilan Midnight Gold, area aman, VoiceOver, mode terang/gelap, Reduce Motion dan Reduce Transparency. Lindungi API baru dengan pemeriksaan SDK dan ketersediaan runtime.
- Pakai perubahan kecil dan ikuti gaya file setempat. Jangan format ulang seluruh bundle. Jangan mengambil bundle dari proyek lain. Pertahankan satu root jurnal, protokol pesan native dan urutan skrip.
- Pertahankan nama database, format cadangan, pemeriksaan revisi, penguncian dan jalur pemulihan. Uji pembacaan data lama sebelum perubahan format. Jangan perluas cakupan Drive.
- `docs/` adalah situs publik. Simpan dokumentasi teknis di `docs/dev/`. Jangan mengganti panduan publik Sideloadly dengan konfigurasi perangkat pribadi.

## Sebelum push

- Jalankan pengujian yang relevan di [README](README.md), `git diff --check`, periksa berkas staged dan jangan gunakan force push. Catat hasil nyata dan batas pengujian di [status proyek](docs/dev/PROJECT_STATUS.md).
- Push ke main yang menyentuh ios/ atau release.yml biasanya menerbitkan IPA. Untuk validasi saja, sertakan `[verify-only]` pada pesan commit **terakhir** yang didorong. Run workflow manual di main tetap menerbitkan rilis.
- Saat merilis, periksa nomor aktual di GitHub Actions, label aplikasi, checksum, OAuth dan URL aset. Bedakan hasil browser, simulator dan iPhone fisik.
