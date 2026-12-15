# Mini Proyek SQL — Analisis Progres Digitasi Bidang

Proyek SQL kecil yang memodelkan alur kerja digitasi bidang tanah:
target desa → bidang terdigitasi → bidang terploting. Tujuannya menjawab
pertanyaan operasional yang biasa muncul di dashboard/rekap progres:

- Berapa progres keseluruhan dan sisa terhadap target?
- Kecamatan dan desa mana yang paling tertinggal?
- Di mana bottleneck-nya: digitasi atau ploting?
- Bagaimana beban kerja antarpetugas?
- Apakah data progresnya bersih, atau ada anomali yang harus dicek?
- Dengan laju ploting 14 hari terakhir, berapa lama lagi selesai?

> **Penting:** semua data di proyek ini **sintetis**. Nama kecamatan, desa,
> dan petugas generik, angkanya dibuat dengan seed tetap. Ini bukan data
> ATR/BPN asli. Yang dimodelkan adalah pola alur kerjanya, bukan datanya.

## Cara menjalankan

Butuh Python saja, tanpa install apa pun (SQLite bawaan Python).

```text
python setup_proyek_sql.py
python jalankan_proyek.py
```

Menjalankan query tertentu saja:

```text
python jalankan_proyek.py 4
python jalankan_proyek.py 4 9 10
```

## Isi proyek

| File | Isi |
|---|---|
| `setup_proyek_sql.py` | Membuat `proyek.db` dari nol: skema 3 tabel + data sintetis deterministik |
| `analisis.sql` | 13 query analisis, masing-masing menjawab satu pertanyaan |
| `jalankan_proyek.py` | Runner: menjalankan query dari `analisis.sql` dan menampilkan hasilnya |
| `laporan_temuan.md` | Temuan utama, rekomendasi, keterbatasan, dan bahan cerita interview |
| `hasil_query.txt` | Output lengkap 13 query, supaya hasil bisa dilihat tanpa menjalankan apa pun |
| `proyek.db` | Database hasil setup (dibuat ulang setiap setup dijalankan) |

## Skema

```text
kecamatan (kecamatan_id, nama_kecamatan)
desa      (desa_id, kecamatan_id, nama_desa, target_bidang,
           petugas_utama, petugas_pendamping)
bidang    (bidang_id, desa_id, status, petugas,
           tanggal_digitasi, tanggal_ploting)
```

- Satu baris `bidang` = satu bidang yang sudah mulai dikerjakan.
- `status` hanya dua: `terdigitasi` (sudah digambar, belum terploting)
  dan `terploting` (sudah terdigitasi dan terploting).
- Bidang yang belum mulai tidak punya baris; jumlahnya didapat dari
  `target_bidang - total_terdigitasi`.

Definisi yang dipakai konsisten di semua query:

```text
total_terdigitasi = terdigitasi + terploting
progres_persen    = terploting / target * 100
sisa              = target - terploting
```

## Tiga belas query analisis

1. **Ringkasan eksekutif** — target, total terdigitasi, terploting, sisa, progres.
2. **Status setiap desa** — `CASE` dengan pengecualian dicek duluan
   (`Cek data` untuk target 0 terisi dan total melebihi target,
   `Selesai` hanya bila terploting tepat sama dengan target).
3. **Rekap per kecamatan** — `JOIN` + `GROUP BY`, progres dan sisa per kecamatan.
4. **Bottleneck ploting** — desa dengan tumpukan terdigitasi-belum-terploting
   terbesar (`HAVING` minimal 20 bidang).
5. **Beban per petugas** — bidang ditangani, persen terploting, hari aktif,
   jumlah desa (`COUNT(DISTINCT ...)`).
6. **Tren 14 hari** — digitasi vs ploting per hari plus kumulatif
   (`UNION` tanggal + window `SUM() OVER`).
7. **Desa paling tertinggal** — progres di bawah 50%, diurutkan dari sisa terbesar.
8. **Tiga desa progres tertinggi per kecamatan** — `ROW_NUMBER() OVER
   (PARTITION BY ...)`.
9. **Pemeriksaan kualitas data** — lima jenis anomali digabung `UNION ALL`.
10. **Estimasi hari selesai** — sisa dibagi laju ploting rata-rata 14 hari (CTE).
11. **Jeda digitasi ke ploting per desa** — rata-rata dan jeda terlama,
    hanya tanggal valid (`julianday`).
12. **Petugas utama dengan desa tertinggal terbanyak** — CTE desa tertinggal
    digabung ke petugas utama (`GROUP_CONCAT`).
13. **Persen terploting dalam 3 hari** — proporsi jeda digitasi→ploting
    maksimal 3 hari dari bidang valid.

Query 11–13 awalnya tantangan lanjutan dan sudah dikerjakan sebagai
bagian dari proyek ini.

## Keterampilan SQL yang ditunjukkan

`WHERE`, `GROUP BY`, `HAVING`, `CASE`, `NULLIF`, `LEFT JOIN`, CTE,
`UNION`/`UNION ALL`, `COUNT(DISTINCT ...)`, window function
(`ROW_NUMBER`, `SUM() OVER`), subquery, dan pemeriksaan kualitas data.
