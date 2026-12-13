# BazarUSU — Aplikasi Marketplace Mahasiswa Universitas Sumatera Utara

> *"Jajanan & Kebutuhan Kampus, Semua Jadi Satu di BazarUSU!"*

**Kelompok Cincau**
* Alfiyana Fadillah Ashary (`241401024`)
* Cindy Aulia (`241401033`)
* Olivia Gabriella Silitonga (`241401051`)

## 1. Deskripsi Singkat Aplikasi

**BazarUSU** adalah aplikasi *mobile* berbasis Android yang dikembangkan menggunakan **Flutter** dan **Firebase** sebagai wadah digital terpusat bagi sivitas akademika Universitas Sumatera Utara (USU) untuk transaksi jual beli jajanan, perlengkapan kuliah, dan produk dana usaha (danusan) mahasiswa.

Aplikasi ini menghubungkan mahasiswa pembeli dan mahasiswa penjual/pelapak dalam satu ekosistem kampus yang terverifikasi, aman, dan praktis.

---

## 2. Fitur-Fitur Utama Aplikasi

### A. Autentikasi & Verifikasi Mahasiswa USU (KTM)
* **Registrasi & Login Terintegrasi:** Pendaftaran akun menggunakan nama lengkap, email kampus, NIM, nomor WhatsApp/telepon, dan kata sandi.
* **Verifikasi Kartu Tanda Mahasiswa (KTM):** Pengguna wajib mengunggah foto KTM saat mendaftar untuk memastikan seluruh pengguna dan pelapak merupakan mahasiswa aktif USU. Status akun akan ditinjau oleh admin sebelum pengguna dapat mengakses beranda atau membuka toko.
* **Privasi Data Terjamin:** Data pribadi dan foto KTM tidak dipublikasikan ke pengguna lain; informasi lokasi/pengiriman hanya digunakan untuk keperluan transaksi.

### B. Fitur untuk Pembeli
* **Eksplorasi Katalog & Pencarian Cerdas:** Menampilkan produk dan toko bazar aktif di lingkungan USU berdasarkan kategori (makanan/jajanan, alat tulis & perlengkapan kuliah, aksesoris & souvenir, dll.) serta kata kunci pencarian.
* **BABU (Bazar Assistant By USU):** Asisten rekomendasi kuliner berbasis AI yang membantu memilihkan dan mengurutkan menu bazar yang paling sesuai dengan permintaan, selera, atau suasana hati (*mood*) pembeli (seperti *mood booster*, *comfort food*, pedas, manis, segar, atau ramah kantong anak kos).
* **Keranjang Belanja & Checkout Fleksibel:** Mendukung pengelolaan keranjang belanja, pemilihan metode pembayaran (termasuk Bayar di Tempat / COD), serta dua opsi pengambilan barang:
  1. **Diantar:** Gratis ongkos kirim untuk area dalam kampus USU hingga Pintu 4, dan tarif **Rp3.000** untuk area di luar batas tersebut.
  2. **Ambil Sendiri di Lapak:** Pengambilan langsung di lokasi lapak bazar tanpa biaya pengiriman hingga waktu danusan tutup.
* **Pelacakan Lokasi GPS & Alamat Tersimpan:** Memudahkan penentuan titik antar secara *real-time* menggunakan GPS maupun penyimpanan alamat rutin di sekitar kampus/kos.
* **Pelacakan Status Pesanan:** Pemantauan proses pesanan secara langsung mulai dari status **Menunggu Penjual**, **Diproses**, hingga **Pesanan Selesai** atau **Ditolak** (disertai alasan).
* **Chat Langsung dengan Penjual:** Fitur obrolan (*in-app chat*) langsung dari halaman produk.
* **Toko & Produk Favorit serta Ulasan:** Menyimpan produk maupun lapak langganan (Ikuti / Favorit) serta memberikan *rating* dan ulasan setelah pesanan diterima.

### C. Fitur untuk Penjual
* **Peralihan Peran Multi-Role:** Mahasiswa yang telah terverifikasi dapat beralih dari akun pembeli ke akun penjual melalui menu Profil dengan mengisi formulir pendaftaran toko (nama toko, deskripsi, kategori, foto toko, dan kontak).
* **Manajemen Produk & Stok:** Menambah, mengubah, dan menghapus daftar produk lengkap dengan foto, harga, deskripsi, dan ketersediaan stok.
* **Pengaturan Profil & Lokasi Lapak GPS:** Menentukan titik koordinat GPS lapak secara *real-time* agar mudah ditemukan pembeli yang memilih opsi Ambil Sendiri.
* **Kelola Pesanan & Chat Pembeli:** Menerima atau menolak pesanan masuk, memperbarui status pengerjaan/pengantaran pesanan, serta membalas pesan pembeli.

### D. Fitur Pengelolaan Admin & Keamanan Ekosistem
* **Dashboard Admin:** Pemantauan statistik pengguna, transaksi, dan aktivitas bazar kampus.
* **Moderasi & Verifikasi KTM:** Antrean peninjauan dan persetujuan foto KTM mahasiswa maupun pengajuan pembukaan toko penjual baru.
* **Manajemen Bazar & Spot Lapak:** Mengatur kategori bazar, kapasitas maksimal lapak, serta lokasi titik lapak di lingkungan fakultas/kampus USU.
* **Manajemen Pengguna & Laporan Pengaduan:** Fitur pelaporan kendala teknis/*bug* maupun pelanggaran produk/penjual, serta pengelolaan peran dan status aktif pengguna oleh admin.

---

## 3. Ringkasan Alur Penggunaan

| Tahap | Peran Terlibat | Ringkasan Aktivitas |
| :--- | :--- | :--- |
| **1. Pendaftaran & Verifikasi** | Mahasiswa & Admin | Mahasiswa membuat akun dengan NIM dan mengunggah foto KTM hingga disetujui admin untuk validasi sivitas aktif. |
| **2. Belanja / Jualan** | Pembeli & Penjual | Pembeli memilih menu (didukung AI BABU) dan menentukan metode antar/ambil. Penjual memproses pesanan melalui antarmuka khusus toko. |
| **3. Penyelesaian & Ulasan** | Pembeli | Pesanan diserahkan, transaksi ditutup, dan pembeli memberikan *rating* serta ulasan performa pelapak. |