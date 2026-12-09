
# SIGAP - Sistem Informasi Gangguan & Pengaduan Kerusakan Fasilitas Kampus

Aplikasi Mobile Flutter untuk pelaporan dan pengelolaan perbaikan fasilitas kampus (Kelompok QRF).

---

##  Pembagian Kontribusi Tim & Pembagian Tugas (Kontributor)

| No | Nama Anggota | Peran & Modul Utama | Tanggung Jawab & Layar yang Dibuat |
|:--:|:---|:---|:---|
| 1 | **Rian** | **Anggota 1:** UI/UX & Tampilan Utama | • Landing Page / Dashboard (Ringkasan & Statistik)<br>• Halaman Login<br>• Halaman Profil & Pengaturan, Ubah Data Diri<br>• Layout Utama (`MainLayout` dengan Bottom Navigation) |
| 2 | **Qisthan** | **Anggota 2:** Modul CRUD, Integrasi UI/UX, & AI Chatbot | • Pengelolaan Laporan Kerusakan Utama<br>• Layar Daftar Laporan & Filter Status<br>• Layar Form Pelaporan (Upload Foto & Urgensi)<br>• Layar Detail Laporan & Timeline Penanganan<br>• AI Chatbot untuk Keperluan Laporan |
| 3 | **Fernando** | **Anggota 3:** Integrasi Firebase, & AI Chatbot | • Pengelolaan Kategori Barang & Lokasi Gedung<br>• Layar Daftar & Detail Kategori/Gedung<br>• Layar Form Master Data, Simulasi State (Loading/Kosong/Gagal)<br>• Integrasi dengan Firebase<br>• AI Chatbot untuk Keperluan Laporan |

---

##  Apa itu SIGAP?

SIGAP adalah aplikasi untuk melaporkan kerusakan fasilitas dalam kampus, seperti adanya kerusakan/ketidaksediaan infrastruktur dalam satu ruangan fakultas. Dalam aplikasi ini siswa/dosen dapat:
* Membuat laporan; membuat sebuah laporan terhadap kerusakan infrastruktur kampus dengan menambahkan lokasi ataupun foto bukti terhadap kerusakan tersebut 
* login: dapat menggunakan NIM
* Melihat riwayat laporan; mengecek status dari pelaporan yang dilakukan apakah sudah selesai atau sedang diproses maupun pengiriman laporan baru. Pengguna aplikasi ini juga dapat melihat laporan dari fakultas lain hal ini hanya fokus ke 5 laporan terbaru saja. Namun, laporan yang sudah diproses/selesai tidak dapat diedit/dihapus lagi.
* notifikasi: ketika laporan dikirim oleh siswa akan ada notifikasi ke admin untuk mengecek sebaliknya siswa akan mendapatkan notifikasi terhadap status laporanya
* admin: mengatur laporan yang dibuat oleh pengguna seperti status laporan yang diterima
* AI pembantu (under construction): terdapat chatbot yang dapat membantu user dalam melakukan pembuatan laporan maupun chatbot yang membantu admin meninjau laporan tersebut apakah merupakan sebuah duplikasi atau laporan yang sudah dilaporkan
* Profil: terdapat profil yang dapat digunakan user untuk mengecek status dirinya sendiri
* database: menggunakan firebase untuk mengatur data pengguna sehingga terisolasi dari pengguna lainnya hal ini juga menyimpan semua laporan yang dibuat oleh user
