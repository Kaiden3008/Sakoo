# Sakoo

Jurnal keuangan pribadi untuk iPhone, dengan antarmuka berbahasa Indonesia dan pencatatan offline. Sakoo mendukung iOS 16 ke atas serta Liquid Glass pada iOS 26 dengan SDK yang sesuai.

[![Sakoo IPA](https://github.com/Kaiden3008/Sakoo/actions/workflows/release.yml/badge.svg)](https://github.com/Kaiden3008/Sakoo/actions/workflows/release.yml) [![Sakoo Simulator](https://github.com/Kaiden3008/Sakoo/actions/workflows/simulator.yml/badge.svg)](https://github.com/Kaiden3008/Sakoo/actions/workflows/simulator.yml)

[Website](https://kaiden3008.github.io/Sakoo/) · [Unduh IPA](https://github.com/Kaiden3008/Sakoo/releases/latest) · [Privasi](https://kaiden3008.github.io/Sakoo/privacy.html) · [Riwayat perubahan](CHANGELOG.md)

## Fitur

- Pemasukan, pengeluaran, transfer, beberapa dompet, pencarian dan pembatalan transaksi.
- Anggaran, tabungan, tagihan, transaksi rutin, utang dan piutang.
- Laporan dan ekspor PDF, Word serta Excel.
- Mode Tamu, kunci PIN atau biometrik, cadangan terenkripsi lokal dan Google Drive opsional.

## Instalasi

1. Sebelum memperbarui, unduh cadangan terenkripsi melalui **Sakoo → Data & cadangan**. Simpan password terpisah.
2. Dari rilis yang sama unduh IPA dan SHA256SUMS.txt. Di PowerShell cocokkan hasil `Get-FileHash .\Sakoo-v*.ipa -Algorithm SHA256` dengan checksum rilis.
3. IPA belum ditandatangani. Gunakan Sideloadly dengan akun Apple sendiri. Pertahankan identitas signing dan Bundle ID saat memperbarui. Akun gratis biasanya memerlukan signing ulang setiap tujuh hari.
4. Cocokkan versi di bawah logo dengan rilis. Periksa jurnal sebelum menghapus salinan lama.

## Pengembangan

Jalankan perintah dari root repo. Untuk tes web gunakan Python 3.12 dan Chromium. Aktifkan virtual environment sesuai sistem operasi sebelum memasang dependensi.

```sh
python -m venv .venv
# macOS / Linux
source .venv/bin/activate
# Windows PowerShell menggunakan .\.venv\Scripts\Activate.ps1
python -m pip install -r tests/requirements.txt
python -m playwright install chromium
python tests/run.py
```

Runner menyediakan server loopback sementara dan menjalankan tes jurnal, tata letak, akun serta volume. Gunakan `CHROMIUM_PATH` untuk memilih executable tertentu. Secara default runner mencari chromium di PATH lalu memakai instalasi Playwright. Layanan iOS dan Google disimulasikan.

### Build iOS

Gunakan macOS dengan Xcode 26 aktif, Python 3, Node.js untuk tes arsip, serta runtime iPhone untuk simulator.

```sh
bash tests/archive.sh
bash ios/build.sh
python3 tests/package.py
bash tests/simulator.sh
```

Build lokal menghasilkan `Sakoo.ipa`. Tanpa `GOOGLE_IOS_CLIENT_ID`, login Google tidak aktif. Untuk konfigurasi OAuth, backup dan pemulihan lihat [GOOGLE.md](docs/dev/GOOGLE.md).

### GitHub Actions

Push ke main yang mengubah `ios/` atau `release.yml` menjalankan **Sakoo IPA**. Workflow memerlukan repository variable `GOOGLE_IOS_CLIENT_ID`. Rilis otomatis menyertakan IPA dan SHA-256. Pesan commit terakhir dengan `[verify-only]` melewati publikasi untuk push tersebut. Menjalankan workflow manual di main tetap menerbitkan rilis. **Sakoo Simulator** berjalan terpisah.

## Melanjutkan pengembangan

Mulai dari [AGENTS.md](AGENTS.md), [status pengujian](docs/dev/PROJECT_STATUS.md), [arsitektur](docs/dev/ARCHITECTURE.md) dan [prioritas](docs/dev/ROADMAP.md).
