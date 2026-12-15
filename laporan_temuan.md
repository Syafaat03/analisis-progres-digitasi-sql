# Laporan Temuan — Analisis Progres Digitasi Bidang

Data sintetis per 15 Desember 2026: 4 kecamatan, 24 desa, target 3.675 bidang,
2.826 bidang sudah terdigitasi (termasuk yang sudah terploting).
Semua angka di laporan ini berasal dari output `analisis.sql` dan bisa
direproduksi dengan `python setup_proyek_sql.py` lalu
`python jalankan_proyek.py`.

## Ringkasan

- Progres keseluruhan **61,6%**: 2.264 dari 3.675 bidang sudah terploting.
- Masih ada **562 bidang** yang sudah terdigitasi tetapi belum terploting.
  Itu tumpukan kerja yang sebenarnya sudah setengah jalan.
- Sisa terhadap target **1.411 bidang**.
- Hanya **2 dari 24 desa** yang selesai (Desa Sukamaju dan Desa Gunungbatu),
  1 desa belum mulai, dan 2 desa berstatus Cek data.

## Temuan 1: Kecamatan Selatan tertinggal jauh

| Kecamatan | Target | Terploting | Belum terploting | Sisa | Progres |
|---|---:|---:|---:|---:|---:|
| Utara | 1.005 | 723 | 106 | 282 | 71,9% |
| Timur | 905 | 575 | 156 | 330 | 63,5% |
| Barat | 815 | 504 | 140 | 311 | 61,8% |
| Selatan | 950 | 462 | 160 | 488 | 48,6% |

Selatan bukan hanya progresnya terendah, sisanya juga terbesar (488 bidang)
dan laju ploting 14 hari terakhirnya paling lambat (10,64 bidang/hari).
Dengan laju itu, estimasi selesainya **45,9 hari**, jauh di atas Utara
(17,9 hari). Kalau ada tambahan tenaga, Selatan yang paling membutuhkan.

## Temuan 2: bottleneck ada di ploting, bukan digitasi

Desa dengan tumpukan terdigitasi-belum-terploting terbesar:

| Desa | Total terdigitasi | Belum terploting | % belum terploting |
|---|---:|---:|---:|
| Sukawangi (Selatan) | 91 | 61 | 67,0% |
| Cijulang (Timur) | 65 | 56 | 86,2% |
| Tanjungrejo (Barat) | 70 | 46 | 65,7% |
| Tanjungsari (Utara) | 107 | 41 | 38,3% |
| Pasirjaya (Selatan) | 91 | 40 | 44,0% |

Di Cijulang, 86,2% bidang yang sudah digambar belum terploting. Artinya
masalahnya bukan kecepatan menggambar, melainkan tahap plotingnya yang
tersendat. Menambah petugas digitasi di desa seperti ini hanya akan
memperbesar tumpukan; yang dibutuhkan bantuan ploting atau pemeriksaan
kenapa plotingnya lambat (koordinat belum lengkap, validasi gagal, dsb).

## Temuan 3: desa prioritas berdasarkan sisa, bukan hanya persen

Sembilan desa progresnya di bawah 50%. Diurutkan dari sisa terbesar,
prioritasnya: Sukawangi (sisa 135, progres 18,2%), Sukamukti (110, 42,1%),
Leuwihalang (110, 0% — belum mulai sama sekali), Tanjungrejo (91, 20,9%),
dan Cijulang (86, 9,5%).

Mengurutkan dari persen saja akan menaruh Leuwihalang di urutan pertama,
padahal sisa Sukawangi lebih besar dan sebagian pekerjaannya sudah
terdigitasi. Untuk keputusan alokasi tenaga, sisa absolut lebih berguna.

## Temuan 4: beban petugas relatif merata, konversi berbeda

| Petugas | Bidang ditangani | Terploting | % terploting | Desa ditangani |
|---|---:|---:|---:|---:|
| Petugas 04 | 600 | 524 | 87,3% | 9 |
| Petugas 03 | 590 | 449 | 76,1% | 10 |
| Petugas 01 | 559 | 447 | 80,0% | 10 |
| Petugas 05 | 556 | 418 | 75,2% | 9 |
| Petugas 02 | 521 | 426 | 81,8% | 8 |

Beban totalnya berkisar 521–600 bidang, tidak timpang. Persen terploting
berkisar 75,2–87,3%, tetapi angka ini **tidak boleh langsung dibaca sebagai
kinerja**: petugas yang kebagian desa tertinggal atau desa bottleneck akan
terlihat lebih rendah walaupun pekerjaannya sama berat. Perbandingan yang
adil harus mengontrol tingkat kesulitan desa yang ditangani.

Query lanjutan memperkuat catatan itu: Petugas 02 menjadi petugas utama
untuk 3 dari 9 desa tertinggal dengan total sisa 304 bidang, terbanyak
di antara semua petugas. Sebaliknya Petugas 04, yang persen terplotingnya
tertinggi, tidak menangani satu pun desa tertinggal sebagai petugas utama.
Jadi perbedaan konversi sebagian mencerminkan pembagian desa, bukan semata
kinerja individu.

## Temuan 5: dalam 14 hari terakhir ploting mengejar digitasi

Selama 2–15 Desember, bidang terdigitasi bertambah 595 dan terploting
bertambah 694. Karena ploting lebih cepat daripada digitasi baru, tumpukan
belum-terploting menyusut sekitar 99 bidang dalam dua minggu. Laju ploting
harian relatif stabil di kisaran 42–60 bidang/hari.

Catatan: tanggal pada data sintetis ini dibuat mundur dari snapshot,
sehingga penurunan digitasi di hari-hari terakhir sebagian adalah artefak
cara data dibuat. Query trennya valid sebagai teknik, tetapi kesimpulan
produktivitas harian dari data ini harus hati-hati.

## Temuan 6: ada anomali data yang harus dibersihkan dulu

Pemeriksaan kualitas data menemukan:

- 1 desa targetnya 0 tetapi ada 14 bidang terisi (Desa Mekarjaya).
- 1 desa total terdigitasi-nya melebihi target (Desa Kedungrejo: 174 dari 170).
- 3 bidang berstatus terploting tanpa tanggal ploting.
- 2 bidang tanggal plotingnya sebelum tanggal digitasi.
- 2 bidang berstatus terdigitasi tetapi tanggal plotingnya terisi.

Dua desa pertama berstatus **Cek data** dan tidak boleh dihitung sebagai
Selesai walaupun progresnya terlihat tinggi. Kedungrejo progresnya 95,3%,
tetapi totalnya melebihi target, jadi ada yang salah di target atau
penghitungannya. Anomali seperti ini harus diselesaikan sebelum angka
progres dilaporkan ke atas.

## Temuan 7: jeda digitasi ke ploting rata-rata hampir 5 hari

Dari 2.259 bidang terploting dengan tanggal valid, hanya 839 bidang
(37,1%) yang terploting dalam 3 hari sejak terdigitasi. Rata-rata jeda
keseluruhan 4,87 hari.

Desa dengan rata-rata jeda terlama adalah Mekarjaya (6,0 hari), tetapi
hanya dari 8 bidang valid dan desanya berstatus Cek data, jadi angka itu
tidak layak dijadikan temuan utama. Berikutnya Tanjungsari (5,29 hari dari
66 bidang), Sukamukti (5,21 hari dari 80 bidang), dan Sidomulyo (5,20 hari
dari 150 bidang). Tanjungsari juga masuk daftar bottleneck, sehingga desa
itu lambat baik dari sisi tumpukan maupun jeda penyelesaian plotingnya.

## Rekomendasi

1. **Fokuskan bantuan ke Kecamatan Selatan**, terutama Sukawangi,
   Leuwihalang, dan Pasirjaya. Estimasi selesai 45,9 hari adalah yang
   terlama dan sisanya terbesar.
2. **Tambah kapasitas ploting, bukan digitasi**, di desa bottleneck
   (Cijulang, Sukawangi, Tanjungrejo). Tumpukan 562 bidang belum terploting
   adalah progres termurah yang bisa dikejar.
3. **Bersihkan dua desa Cek data** (Mekarjaya dan Kedungrejo) sebelum
   rekap berikutnya, dan perbaiki 7 baris bidang dengan tanggal/status
   tidak konsisten.
4. **Jangan menilai petugas dari persen terploting mentah.** Bandingkan
   dengan mempertimbangkan desa yang ditangani, atau gunakan laju
   penyelesaian terhadap sisa desa masing-masing.

## Keterbatasan

- Data sintetis dengan profil progres yang dirancang; pola temuannya
  ilustratif, bukan gambaran wilayah nyata mana pun.
- Tanggal dibuat mundur dari satu snapshot, jadi analisis tren harian
  hanya demonstrasi teknik query.
- Estimasi hari selesai mengasumsikan laju ploting 14 hari terakhir
  konstan dan tidak memperhitungkan kesulitan sisa bidang, hari libur,
  atau perubahan jumlah petugas.
- Satu bidang hanya punya satu petugas tercatat; kerja sama dua petugas
  pada bidang yang sama tidak termodelkan.

## Bahan cerita interview (jujur)

> Saya membuat mini proyek SQL yang memodelkan alur progres digitasi bidang
> dari pengalaman saya mengelola tracker spreadsheet: target per desa,
> bidang terdigitasi, dan bidang terploting, lengkap dengan kasus
> pengecualian seperti target nol dan total melebihi target. Datanya
> sintetis supaya tidak memakai data kantor. Dengan SQLite saya menulis
> tiga belas query analisis: rekap per kecamatan, status desa dengan CASE,
> bottleneck ploting dengan HAVING, beban petugas, tren harian dengan
> window function, pemeriksaan kualitas data, estimasi hari selesai dari
> laju 14 hari, jeda digitasi ke ploting, dan pembagian desa tertinggal
> antarpetugas. Temuan utamanya, bottleneck ada di tahap ploting dan
> satu kecamatan tertinggal jauh sehingga butuh tambahan tenaga di sana.

Yang tidak diklaim: SQL sebagai pengalaman kerja produksi. Ini proyek
belajar yang dikerjakan sendiri untuk membuktikan dasar SQL-nya nyata.
