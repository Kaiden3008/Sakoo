# Arsitektur Sakoo

## Lapisan

| Lokasi | Tanggung jawab |
|---|---|
| `ios/Sakoo.swift` | SwiftUI, navigasi, lembar menu, pelindung layar, biometrik, Keychain, berbagi file dan WKWebView |
| `ios/Drive.swift` | OAuth dengan PKCE, token Keychain, API Drive, rotasi cadangan dan enkripsi arsip |
| `ios/Web/index.html` | Dokumen lokal, kebijakan konten dan urutan pemuatan skrip |
| `ios/Web/bundle.js` | React terbundel, model dan validasi jurnal, transaksi, laporan, tur, IndexedDB dan penguncian |
| `ios/Web/cloud.js` | Panel akun, pengamatan revisi jurnal, antrean dan percobaan ulang backup |
| `ios/Web/zip.js`, CSS, `guide/` | Ekspor, tema, penyesuaian layar dan ilustrasi yang dipilih berdasarkan ID langkah |
| `docs/` | GitHub Pages statis. Terpisah dari aplikasi offline |
| `tests/`, `.github/workflows/` | Regresi browser, kompatibilitas arsip, verifikasi IPA, simulator dan rilis |

## Alur data

1. Swift memuat Web/index.html dari paket. Halaman memanggil `window.webkit.messageHandlers.sakoo` untuk layanan native. Handler memeriksa frame utama dan URL file. Navigasi Swift mengirim pilihan tab ke `window.sakTab`.
2. Jurnal aktual memakai IndexedDB `ritme` versi 2, object store `books`. Kunci penting meliputi `local`, `setup` dan `screen-lock-v1`. Nama lama dipertahankan untuk kompatibilitas. Preferensi tertentu berada di localStorage.
3. Mutasi divalidasi sebelum ditulis. Revisi dan status kunci diperiksa saat commit untuk mencegah penimpaan data lama. Kunci aplikasi mengaktifkan enkripsi jurnal lokal. Biometrik memakai Keychain dan autentikasi iOS.
4. Drive bersifat opsional. Perubahan revisi jurnal pribadi memicu backup saat aplikasi terbuka, tidak terkunci dan online. Arsip memakai PBKDF2-SHA256 dan AES-256-GCM. Data contoh dikecualikan. Pemulihan memvalidasi dan menampilkan pratinjau sebelum mengganti jurnal. Detail operasional ada di [GOOGLE.md](GOOGLE.md).
5. Pemeriksaan versi opsional menghubungi GitHub Releases. Situs dan repo tidak menerima jurnal dari alur tersebut.

## Paket

`ios/build.sh` menggunakan swiftc dan SDK Xcode, membuat ikon serta Info.plist, menyisipkan nomor build ke salinan HTML dan mengarsipkan Payload. Versi produk berasal dari skrip dan nomor build dari GITHUB_RUN_NUMBER. Tidak ada proyek Xcode, sumber modul React terpisah atau pipeline npm di repo ini. Lisensi pustaka tersedia di `ios/Web/licenses.txt`.
