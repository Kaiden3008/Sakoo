# Sakoo • Google dan Drive dari Windows

Mode Tamu bisa langsung dipakai tanpa akun. Google menghubungkan satu akun ke jurnal di iPhone. Login tidak mengunggah jurnal, menggabungkan data, atau membuka kunci PIN. Untuk akun baru atau setelah keluar dari Google, aktifkan backup sendiri. Siapa pun yang bisa membuka jurnal lokal akan tetap bisa membacanya setelah keluar dari Google. Aktifkan kunci Sakoo secara terpisah.

## 1. Siapkan iPhone

1. Simpan cadangan lokal terenkripsi lewat **logo Sakoo → Data & cadangan → Unduh cadangan**. Simpan file dan password terpisah. Jangan hapus aplikasi lama.
2. Unduh [Sakoo-v*.ipa dari rilis terbaru](https://github.com/Kaiden3008/Sakoo/releases/latest) ke Windows. Sign dengan Sideloadly, akun Apple dan pengaturan Bundle ID yang sama. Gunakan kabel data dan percayai komputer jika diminta. Akun Apple gratis biasanya memerlukan signing ulang tiap tujuh hari.
3. Jika belum punya jurnal, pilih **Lewati tur → Lanjut sebagai Tamu → Langsung mulai dengan Rp0**. Untuk jurnal lama langsung buka **logo Sakoo → Pengaturan**. Pada build tanpa OAuth, salin **Bundle ID** di bagian Mode Tamu. Nilai bawaan adalah `app.sakoo.journal`. Pakai nilai aktual yang ditampilkan sesudah signing.
4. Pastikan akun Google punya ruang Drive dan bisa dipakai sebagai akun penguji. Akun pribadi biasanya lebih mudah karena akun kantor bisa dibatasi administrator.

## 2. Buat proyek dan izin Google

1. Buka [Google Cloud Console](https://console.cloud.google.com/projectcreate), masuk dan buat proyek bernama Sakoo. Pilih proyek itu di bilah atas dan gunakan proyek yang sama sampai selesai.
2. Buka [Google Drive API](https://console.cloud.google.com/apis/library/drive.googleapis.com) dan klik **Enable / Aktifkan**.
3. Buka [Google Auth Platform](https://console.cloud.google.com/auth/overview) → **Get started**. Isi nama Sakoo, email dukungan dan email kontak. Pilih **External** untuk Gmail pribadi, setujui ketentuan dan buat konfigurasi.
4. Di [Audience](https://console.cloud.google.com/auth/audience) pertahankan **Testing** untuk pemakaian pribadi. Di **Test users → Add users**, masukkan alamat Gmail yang akan dipakai di iPhone.
5. Di [Data Access](https://console.cloud.google.com/auth/scopes) pilih **Add or remove scopes**. Pilih atau tambahkan manual `openid`, `https://www.googleapis.com/auth/userinfo.email`, `https://www.googleapis.com/auth/userinfo.profile` dan `https://www.googleapis.com/auth/drive.appdata`. Klik **Update → Save**. Akses penuh Drive tidak diperlukan.
6. Buka [Clients](https://console.cloud.google.com/auth/clients) → **Create client → iOS**. Nama bebas, misalnya Sakoo iPhone. Masukkan Bundle ID dari langkah 1. Untuk sideload pribadi, kosongkan App Store ID dan Team ID jika opsional. Jangan aktifkan App Check yang memerlukan integrasi tambahan.
7. Klik **Create**. Salin **Client ID** lengkap yang berakhiran `.apps.googleusercontent.com`. Gunakan client jenis iOS. Tidak perlu mengatur redirect web, mengunduh kunci service account, atau membuat client secret. Client ID akan terlihat dalam IPA dan memang merupakan pengenal publik.

## 3. Pasang ke GitHub dan build

1. Buka [Settings → Secrets and variables → Actions → Variables](https://github.com/Kaiden3008/Sakoo/settings/variables/actions) dengan akun pemilik repo Sakoo.
2. Klik **New repository variable**. Isi Name dengan `GOOGLE_IOS_CLIENT_ID` dan Value dengan Client ID lengkap tanpa kutip atau spasi. Klik **Add variable**. Jangan masukkan password atau token. Mengubah variabel saja tidak mengubah IPA yang sudah ada.
3. Buka [Actions → Sakoo IPA](https://github.com/Kaiden3008/Sakoo/actions/workflows/release.yml) → **Run workflow → main → Run workflow**. Tunggu tanda centang hijau. Build berikutnya otomatis membaca variabel yang sama.
4. Buka [Releases](https://github.com/Kaiden3008/Sakoo/releases/latest). Cek catatan **OAuth Google terpasang** dan nomor build yang baru. Unduh Sakoo-v*.ipa, lalu install sebagai update melalui Sideloadly dengan pengaturan yang sama. Jika memakai PowerShell, bandingkan hasil `Get-FileHash .\\Sakoo-v*.ipa -Algorithm SHA256` dengan SHA256SUMS.txt sebelum signing.

## 4. Hubungkan akun dan uji

1. Ketuk **Masuk dengan Google** di layar awal atau **logo Sakoo → Pengaturan**. Pilih email penguji di halaman resmi Google. Jika jurnal baru, pilih **Mulai catat uang** lalu selesaikan pengaturan. Jangan pilih jurnal contoh untuk menguji backup.
2. Buka **logo Sakoo → Data & cadangan → Izinkan folder Sakoo di Drive**. Pilih Gmail yang sama dan izinkan akses data aplikasi. File disimpan di folder privat aplikasi sehingga tidak terlihat di daftar file biasa di Drive.
3. Kalau sudah ada cadangan di akun tersebut, buka **Lihat cadangan Drive** dan periksa isinya dahulu sebelum mengaktifkan backup baru.
4. Pilih **Aktifkan backup otomatis**, buat password khusus minimal 12 karakter, ketik ulang, dan pilih **Enkripsi dan aktifkan**. Gunakan password panjang dan unik. Simpan di pengelola password. Google, Face ID dan kode pemulihan PIN tidak dapat mengganti password cadangan.
5. Tunggu waktu keberhasilan muncul. Buat transaksi uji di jurnal pribadi. Biarkan Sakoo terbuka dan tidak terkunci setidaknya lima detik, lalu tunggu hingga waktu backup berubah. Saat offline, jurnal lokal tetap berfungsi. Sakoo mencoba kembali ketika terbuka, tidak terkunci dan jaringan tersedia. iOS tidak menjamin unggahan saat aplikasi ditutup.
6. Pilih **Lihat cadangan Drive → Periksa** dan masukkan password. Cocokkan saldo dan jumlah catatan. Pilih **Batal** untuk pengujian. Untuk pemulihan sebenarnya, pilih **Cadangkan lalu ganti**, simpan cadangan jurnal saat ini lalu konfirmasi penggantian. Di iPhone baru buat jurnal Tamu Rp0 dahulu dan hubungkan akun yang sama. Jangan lakukan penggantian bila isi pratinjau keliru.

## Batas dan keamanan

- Sakoo mengenkripsi isi jurnal secara lokal dengan AES-256-GCM dan PBKDF2-SHA256. Refresh token dan password otomatis disimpan di Keychain perangkat, tersedia saat iPhone terbuka. Google dapat melihat metadata file seperti ukuran dan waktu unggah. Login Google adalah koneksi akun untuk backup, bukan sinkronisasi dua arah atau pengganti kunci aplikasi.
- Lima slot berputar per koneksi perangkat. Perubahan setelah lima unggahan dapat menimpa versi terlama. Daftar menampilkan hingga 30 file terbaru dari akun dan proyek yang sama. Simpan salinan lokal berkala juga. Tetap gunakan proyek Google Cloud yang sama.
- **Matikan backup otomatis** menghapus password tersimpan dan mempertahankan file di Drive. **Keluar dari Google** menghapus koneksi lokal serta password tanpa menghapus jurnal atau file Drive. Untuk mencabut akses Google juga, gunakan [koneksi akun Google](https://myaccount.google.com/connections).
- Dalam mode External Testing, refresh token untuk Drive biasanya kedaluwarsa sesudah tujuh hari. Keluar dan masuk lagi, beri izin Drive dan aktifkan kembali backup bila diminta. Sebelum memakai Production atau membagikan ke orang lain, periksa persyaratan verifikasi dan kebijakan privasi Google.
- Jika muncul `access_denied`, cek Test users dan izin akun. Jika muncul `redirect_uri_mismatch` atau login tidak kembali ke Sakoo, cek jenis client iOS, Bundle ID sesudah signing, variabel GitHub dan nomor build. Jika Drive gagal, cek API, izin, jaringan, dan kuota. Jangan menghapus instalasi lama untuk mengatasi error.
