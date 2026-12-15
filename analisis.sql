-- Mini proyek SQL: Analisis Progres Digitasi Bidang
-- Setiap query diawali penanda -- @query supaya jalankan_proyek.py
-- bisa menjalankannya satu per satu dengan judulnya.
--
-- Definisi yang dipakai konsisten di semua query:
--   total_terdigitasi = bidang berstatus terdigitasi + terploting
--   terdigitasi_belum = bidang berstatus terdigitasi (sudah digambar,
--                       belum terploting)
--   progres_persen    = terploting / target * 100

-- @query 01 Ringkasan eksekutif
SELECT
    (SELECT SUM(target_bidang) FROM desa) AS target_total,
    COUNT(*) AS total_terdigitasi,
    SUM(CASE WHEN status = 'terploting' THEN 1 ELSE 0 END) AS terploting,
    SUM(CASE WHEN status = 'terdigitasi' THEN 1 ELSE 0 END) AS terdigitasi_belum,
    (SELECT SUM(target_bidang) FROM desa)
        - SUM(CASE WHEN status = 'terploting' THEN 1 ELSE 0 END) AS sisa_terhadap_target,
    ROUND(
        100.0 * SUM(CASE WHEN status = 'terploting' THEN 1 ELSE 0 END)
        / (SELECT SUM(target_bidang) FROM desa),
        1
    ) AS progres_persen
FROM bidang;

-- @query 02 Status setiap desa (logika CASE, pengecualian dicek duluan)
WITH per_desa AS (
    SELECT
        k.nama_kecamatan,
        d.nama_desa,
        d.target_bidang AS target,
        COUNT(b.bidang_id) AS total_terdigitasi,
        SUM(CASE WHEN b.status = 'terploting' THEN 1 ELSE 0 END) AS terploting,
        SUM(CASE WHEN b.status = 'terdigitasi' THEN 1 ELSE 0 END) AS terdigitasi_belum
    FROM desa d
    JOIN kecamatan k ON k.kecamatan_id = d.kecamatan_id
    LEFT JOIN bidang b ON b.desa_id = d.desa_id
    GROUP BY k.nama_kecamatan, d.nama_desa, d.target_bidang
)
SELECT
    nama_kecamatan,
    nama_desa,
    target,
    terploting,
    terdigitasi_belum,
    total_terdigitasi,
    CASE
        WHEN target = 0 AND total_terdigitasi > 0 THEN 'Cek data'
        WHEN target = 0 THEN 'Tidak ada target'
        WHEN total_terdigitasi > target THEN 'Cek data'
        WHEN terploting = target THEN 'Selesai'
        WHEN total_terdigitasi > 0 THEN 'Sedang dikerjakan'
        ELSE 'Belum mulai'
    END AS status
FROM per_desa
ORDER BY nama_kecamatan, nama_desa;

-- @query 03 Rekap progres per kecamatan
WITH per_desa AS (
    SELECT
        d.kecamatan_id,
        d.target_bidang AS target,
        COUNT(b.bidang_id) AS total_terdigitasi,
        SUM(CASE WHEN b.status = 'terploting' THEN 1 ELSE 0 END) AS terploting,
        SUM(CASE WHEN b.status = 'terdigitasi' THEN 1 ELSE 0 END) AS terdigitasi_belum
    FROM desa d
    LEFT JOIN bidang b ON b.desa_id = d.desa_id
    GROUP BY d.desa_id, d.kecamatan_id, d.target_bidang
)
SELECT
    k.nama_kecamatan,
    COUNT(*) AS jumlah_desa,
    SUM(p.target) AS target,
    SUM(p.terploting) AS terploting,
    SUM(p.terdigitasi_belum) AS terdigitasi_belum,
    SUM(p.total_terdigitasi) AS total_terdigitasi,
    SUM(p.target) - SUM(p.terploting) AS sisa,
    ROUND(100.0 * SUM(p.terploting) / NULLIF(SUM(p.target), 0), 1) AS progres_persen
FROM per_desa p
JOIN kecamatan k ON k.kecamatan_id = p.kecamatan_id
GROUP BY k.nama_kecamatan
ORDER BY progres_persen DESC;

-- @query 04 Bottleneck ploting (sudah terdigitasi, belum terploting)
SELECT
    k.nama_kecamatan,
    d.nama_desa,
    COUNT(*) AS total_terdigitasi,
    SUM(CASE WHEN b.status = 'terdigitasi' THEN 1 ELSE 0 END) AS belum_terploting,
    ROUND(
        100.0 * SUM(CASE WHEN b.status = 'terdigitasi' THEN 1 ELSE 0 END) / COUNT(*),
        1
    ) AS persen_belum_terploting
FROM desa d
JOIN kecamatan k ON k.kecamatan_id = d.kecamatan_id
JOIN bidang b ON b.desa_id = d.desa_id
GROUP BY k.nama_kecamatan, d.nama_desa
HAVING SUM(CASE WHEN b.status = 'terdigitasi' THEN 1 ELSE 0 END) >= 20
ORDER BY belum_terploting DESC
LIMIT 8;

-- @query 05 Beban dan konversi kerja per petugas
SELECT
    petugas,
    COUNT(*) AS bidang_ditangani,
    SUM(CASE WHEN status = 'terploting' THEN 1 ELSE 0 END) AS terploting,
    SUM(CASE WHEN status = 'terdigitasi' THEN 1 ELSE 0 END) AS belum_terploting,
    ROUND(
        100.0 * SUM(CASE WHEN status = 'terploting' THEN 1 ELSE 0 END) / COUNT(*),
        1
    ) AS persen_terploting,
    COUNT(DISTINCT tanggal_digitasi) AS hari_aktif_digitasi,
    COUNT(DISTINCT desa_id) AS desa_ditangani
FROM bidang
GROUP BY petugas
ORDER BY bidang_ditangani DESC;

-- @query 06 Tren digitasi vs ploting 14 hari terakhir
WITH tanggal AS (
    SELECT DISTINCT tanggal_digitasi AS tanggal FROM bidang
    UNION
    SELECT DISTINCT tanggal_ploting AS tanggal FROM bidang
),
per_hari AS (
    SELECT
        t.tanggal,
        (SELECT COUNT(*) FROM bidang b WHERE b.tanggal_digitasi = t.tanggal) AS terdigitasi_hari_ini,
        (SELECT COUNT(*) FROM bidang b WHERE b.tanggal_ploting = t.tanggal) AS terploting_hari_ini
    FROM tanggal t
    WHERE t.tanggal IS NOT NULL
      AND t.tanggal >= date((SELECT MAX(tanggal_digitasi) FROM bidang), '-13 days')
)
SELECT
    tanggal,
    terdigitasi_hari_ini,
    terploting_hari_ini,
    terdigitasi_hari_ini - terploting_hari_ini AS selisih,
    SUM(terdigitasi_hari_ini) OVER (ORDER BY tanggal) AS kumulatif_digitasi_14_hari,
    SUM(terploting_hari_ini) OVER (ORDER BY tanggal) AS kumulatif_ploting_14_hari
FROM per_hari
ORDER BY tanggal;

-- @query 07 Desa paling tertinggal (progres rendah, sisa besar)
WITH per_desa AS (
    SELECT
        k.nama_kecamatan,
        d.nama_desa,
        d.target_bidang AS target,
        SUM(CASE WHEN b.status = 'terploting' THEN 1 ELSE 0 END) AS terploting,
        COUNT(b.bidang_id) AS total_terdigitasi
    FROM desa d
    JOIN kecamatan k ON k.kecamatan_id = d.kecamatan_id
    LEFT JOIN bidang b ON b.desa_id = d.desa_id
    GROUP BY k.nama_kecamatan, d.nama_desa, d.target_bidang
)
SELECT
    nama_kecamatan,
    nama_desa,
    target,
    terploting,
    target - terploting AS sisa,
    ROUND(100.0 * terploting / NULLIF(target, 0), 1) AS progres_persen
FROM per_desa
WHERE target > 0
  AND total_terdigitasi <= target
  AND 100.0 * terploting / target < 50
ORDER BY sisa DESC;

-- @query 08 Tiga desa dengan progres tertinggi per kecamatan (window function)
WITH per_desa AS (
    SELECT
        k.nama_kecamatan,
        d.nama_desa,
        d.target_bidang AS target,
        SUM(CASE WHEN b.status = 'terploting' THEN 1 ELSE 0 END) AS terploting
    FROM desa d
    JOIN kecamatan k ON k.kecamatan_id = d.kecamatan_id
    LEFT JOIN bidang b ON b.desa_id = d.desa_id
    GROUP BY k.nama_kecamatan, d.nama_desa, d.target_bidang
),
peringkat AS (
    SELECT
        nama_kecamatan,
        nama_desa,
        target,
        terploting,
        ROUND(100.0 * terploting / NULLIF(target, 0), 1) AS progres_persen,
        ROW_NUMBER() OVER (
            PARTITION BY nama_kecamatan
            ORDER BY 100.0 * terploting / NULLIF(target, 0) DESC,
                     terploting DESC,
                     nama_desa
        ) AS peringkat
    FROM per_desa
    WHERE target > 0
)
SELECT nama_kecamatan, peringkat, nama_desa, target, terploting, progres_persen
FROM peringkat
WHERE peringkat <= 3
ORDER BY nama_kecamatan, peringkat;

-- @query 09 Pemeriksaan kualitas data
WITH per_desa AS (
    SELECT
        d.nama_desa,
        d.target_bidang AS target,
        COUNT(b.bidang_id) AS total_terdigitasi
    FROM desa d
    LEFT JOIN bidang b ON b.desa_id = d.desa_id
    GROUP BY d.nama_desa, d.target_bidang
)
SELECT 'Target 0 tetapi ada bidang terisi' AS masalah, COUNT(*) AS jumlah, GROUP_CONCAT(nama_desa, ', ') AS contoh
FROM per_desa WHERE target = 0 AND total_terdigitasi > 0
UNION ALL
SELECT 'Total terdigitasi melebihi target', COUNT(*), GROUP_CONCAT(nama_desa, ', ')
FROM per_desa WHERE target > 0 AND total_terdigitasi > target
UNION ALL
SELECT 'Status terploting tanpa tanggal ploting', COUNT(*), GROUP_CONCAT(bidang_id, ', ')
FROM bidang WHERE status = 'terploting' AND tanggal_ploting IS NULL
UNION ALL
SELECT 'Tanggal ploting sebelum tanggal digitasi', COUNT(*), GROUP_CONCAT(bidang_id, ', ')
FROM bidang WHERE tanggal_ploting IS NOT NULL AND tanggal_ploting < tanggal_digitasi
UNION ALL
SELECT 'Status terdigitasi tetapi tanggal ploting terisi', COUNT(*), GROUP_CONCAT(bidang_id, ', ')
FROM bidang WHERE status = 'terdigitasi' AND tanggal_ploting IS NOT NULL;

-- @query 10 Estimasi hari selesai per kecamatan (laju ploting 14 hari)
WITH sisa_per_kecamatan AS (
    SELECT
        k.kecamatan_id,
        k.nama_kecamatan,
        SUM(d.target_bidang) - (
            SELECT COUNT(*)
            FROM bidang b
            JOIN desa d2 ON d2.desa_id = b.desa_id
            WHERE d2.kecamatan_id = k.kecamatan_id AND b.status = 'terploting'
        ) AS sisa
    FROM kecamatan k
    JOIN desa d ON d.kecamatan_id = k.kecamatan_id
    GROUP BY k.kecamatan_id, k.nama_kecamatan
),
laju AS (
    SELECT
        d.kecamatan_id,
        COUNT(*) / 14.0 AS ploting_per_hari
    FROM bidang b
    JOIN desa d ON d.desa_id = b.desa_id
    WHERE b.status = 'terploting'
      AND b.tanggal_ploting >= date((SELECT MAX(tanggal_ploting) FROM bidang), '-13 days')
    GROUP BY d.kecamatan_id
)
SELECT
    s.nama_kecamatan,
    s.sisa,
    ROUND(l.ploting_per_hari, 2) AS ploting_per_hari_14_hari,
    CASE
        WHEN l.ploting_per_hari > 0 THEN ROUND(s.sisa / l.ploting_per_hari, 1)
        ELSE NULL
    END AS estimasi_hari_selesai
FROM sisa_per_kecamatan s
LEFT JOIN laju l ON l.kecamatan_id = s.kecamatan_id
ORDER BY estimasi_hari_selesai DESC;

-- @query 11 Desa dengan jeda digitasi ke ploting rata-rata terlama
SELECT
    k.nama_kecamatan,
    d.nama_desa,
    COUNT(*) AS bidang_terploting,
    ROUND(AVG(julianday(b.tanggal_ploting) - julianday(b.tanggal_digitasi)), 2) AS rata_rata_jeda_hari,
    MAX(julianday(b.tanggal_ploting) - julianday(b.tanggal_digitasi)) AS jeda_terlama_hari
FROM desa d
JOIN kecamatan k ON k.kecamatan_id = d.kecamatan_id
JOIN bidang b ON b.desa_id = d.desa_id
WHERE b.status = 'terploting'
  AND b.tanggal_digitasi IS NOT NULL
  AND b.tanggal_ploting IS NOT NULL
  AND julianday(b.tanggal_ploting) - julianday(b.tanggal_digitasi) >= 0
GROUP BY k.nama_kecamatan, d.nama_desa
ORDER BY rata_rata_jeda_hari DESC
LIMIT 10;

-- @query 12 Petugas utama dengan desa tertinggal terbanyak
WITH per_desa AS (
    SELECT
        d.petugas_utama,
        d.nama_desa,
        d.target_bidang AS target,
        SUM(CASE WHEN b.status = 'terploting' THEN 1 ELSE 0 END) AS terploting,
        COUNT(b.bidang_id) AS total_terdigitasi
    FROM desa d
    LEFT JOIN bidang b ON b.desa_id = d.desa_id
    GROUP BY d.petugas_utama, d.nama_desa, d.target_bidang
),
tertinggal AS (
    SELECT *
    FROM per_desa
    WHERE target > 0
      AND total_terdigitasi <= target
      AND 100.0 * terploting / target < 50
)
SELECT
    petugas_utama,
    COUNT(*) AS jumlah_desa_tertinggal,
    SUM(target - terploting) AS total_sisa_bidang,
    GROUP_CONCAT(nama_desa, ', ') AS daftar_desa
FROM tertinggal
GROUP BY petugas_utama
ORDER BY jumlah_desa_tertinggal DESC, total_sisa_bidang DESC;

-- @query 13 Persen bidang terploting dalam 3 hari sejak terdigitasi
SELECT
    COUNT(*) AS total_bidang_valid,
    SUM(
        CASE
            WHEN julianday(tanggal_ploting) - julianday(tanggal_digitasi) <= 3 THEN 1
            ELSE 0
        END
    ) AS ploting_maks_3_hari,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN julianday(tanggal_ploting) - julianday(tanggal_digitasi) <= 3 THEN 1
                ELSE 0
            END
        ) / COUNT(*),
        1
    ) AS persen_maks_3_hari
FROM bidang
WHERE status = 'terploting'
  AND tanggal_digitasi IS NOT NULL
  AND tanggal_ploting IS NOT NULL
  AND julianday(tanggal_ploting) - julianday(tanggal_digitasi) >= 0;
