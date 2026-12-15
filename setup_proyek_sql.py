"""Setup mini proyek SQL: Analisis Progres Digitasi Bidang.

Membuat proyek.db berisi data SINTETIS yang dimodelkan dari alur kerja
digitasi bidang (target -> terdigitasi -> terploting). Ini bukan data
ATR/BPN asli dan nama desa/petugasnya generik.

Jalankan sekali:
    python setup_proyek_sql.py

Aman dijalankan ulang. Database dibuat dari nol setiap kali dan datanya
deterministik (seed tetap), jadi hasil query selalu sama.
Hanya memakai sqlite3 bawaan Python.
"""

import os
import random
import sqlite3
from datetime import date, timedelta

HERE = os.path.dirname(os.path.abspath(__file__))
DB = os.path.join(HERE, "proyek.db")
END_DATE = date(2026, 12, 15)

if os.path.exists(DB):
    os.remove(DB)

con = sqlite3.connect(DB)
con.execute("PRAGMA foreign_keys = ON")
cur = con.cursor()

cur.executescript(
    """
    CREATE TABLE kecamatan (
        kecamatan_id INTEGER PRIMARY KEY,
        nama_kecamatan TEXT NOT NULL UNIQUE
    );

    CREATE TABLE desa (
        desa_id INTEGER PRIMARY KEY,
        kecamatan_id INTEGER NOT NULL REFERENCES kecamatan(kecamatan_id),
        nama_desa TEXT NOT NULL,
        target_bidang INTEGER NOT NULL CHECK (target_bidang >= 0),
        petugas_utama TEXT NOT NULL,
        petugas_pendamping TEXT
    );

    CREATE TABLE bidang (
        bidang_id INTEGER PRIMARY KEY,
        desa_id INTEGER NOT NULL REFERENCES desa(desa_id),
        status TEXT NOT NULL CHECK (status IN ('terdigitasi', 'terploting')),
        petugas TEXT NOT NULL,
        tanggal_digitasi TEXT,
        tanggal_ploting TEXT
    );

    CREATE INDEX idx_bidang_desa ON bidang(desa_id);
    CREATE INDEX idx_bidang_status ON bidang(status);
    CREATE INDEX idx_bidang_tanggal_digitasi ON bidang(tanggal_digitasi);
    CREATE INDEX idx_bidang_tanggal_ploting ON bidang(tanggal_ploting);
    """
)

# ---------------------------------------------------------------------------
# Data referensi sintetis
# ---------------------------------------------------------------------------
kecamatan = [(1, "Kecamatan Utara"), (2, "Kecamatan Selatan"),
             (3, "Kecamatan Timur"), (4, "Kecamatan Barat")]
cur.executemany("INSERT INTO kecamatan VALUES (?, ?)", kecamatan)

petugas = ["Petugas 01", "Petugas 02", "Petugas 03", "Petugas 04", "Petugas 05"]

# Profil progres dibuat bervariasi supaya analisisnya punya temuan:
# ada desa selesai, hampir selesai, tertinggal, belum mulai, dan anomali.
# (kecamatan_id, nama_desa, target, rasio_terploting, rasio_belum_dari_sisa)
profil_desa = [
    (1, "Desa Sukamaju",      180, 1.00, 0.00),  # selesai
    (1, "Desa Mekarsari",     210, 0.92, 0.35),
    (1, "Desa Karangrejo",    160, 0.78, 0.45),
    (1, "Desa Sumberjaya",    195, 0.64, 0.30),
    (1, "Desa Tanjungsari",   140, 0.47, 0.55),  # bottleneck ploting
    (1, "Desa Wonorejo",      120, 0.28, 0.25),

    (2, "Desa Banyuasih",     175, 0.88, 0.30),
    (2, "Desa Cikawung",      150, 0.71, 0.40),
    (2, "Desa Margasari",     220, 0.55, 0.35),
    (2, "Desa Pasirjaya",     130, 0.39, 0.50),
    (2, "Desa Sukawangi",     165, 0.18, 0.45),
    (2, "Desa Leuwihalang",   110, 0.00, 0.00),  # belum mulai

    (3, "Desa Gunungbatu",    200, 1.00, 0.00),  # selesai
    (3, "Desa Cibodas",       145, 0.84, 0.25),
    (3, "Desa Rawajati",      185, 0.67, 0.60),  # bottleneck ploting
    (3, "Desa Sukapura",      155, 0.51, 0.30),
    (3, "Desa Mekarwangi",    125, 0.33, 0.40),
    (3, "Desa Cijulang",       95, 0.09, 0.65),

    (4, "Desa Kedungrejo",    170, 0.95, 0.20),
    (4, "Desa Sidomulyo",     205, 0.73, 0.35),
    (4, "Desa Karangsari",    135, 0.58, 0.45),
    (4, "Desa Sukamukti",     190, 0.42, 0.30),
    (4, "Desa Tanjungrejo",   115, 0.21, 0.50),
    (4, "Desa Mekarjaya",       0, 0.00, 0.00),  # anomali: target 0, diisi manual
]

random.seed(20261215)
desa_rows = []
bidang_rows = []
bidang_id = 1


def tambah_bidang(desa_id, status, petugas_utama, petugas_pendamping):
    global bidang_id
    # 70% dikerjakan petugas utama, 30% pendamping (kalau ada).
    pekerja = petugas_utama
    if petugas_pendamping and random.random() < 0.30:
        pekerja = petugas_pendamping

    if status == "terploting":
        # Ambil pasangan tanggal digitasi-ploting (jeda 0-10 hari) yang
        # seluruhnya berada dalam 50 hari terakhir.
        while True:
            hari_lalu = random.randint(0, 49)
            jeda = random.randint(0, 10)
            if jeda <= hari_lalu:
                break
        tgl_digitasi = END_DATE - timedelta(days=hari_lalu)
        tgl_ploting = tgl_digitasi + timedelta(days=jeda)
    else:
        hari_lalu = random.randint(0, 49)
        tgl_digitasi = END_DATE - timedelta(days=hari_lalu)
        tgl_ploting = None

    bidang_rows.append((
        bidang_id,
        desa_id,
        status,
        pekerja,
        tgl_digitasi.isoformat(),
        tgl_ploting.isoformat() if tgl_ploting else None,
    ))
    bidang_id += 1


for idx, (kec_id, nama, target, rasio_ploting, rasio_belum) in enumerate(profil_desa):
    desa_id = idx + 1
    utama = petugas[idx % len(petugas)]
    pendamping = petugas[(idx + 2) % len(petugas)]
    desa_rows.append((desa_id, kec_id, nama, target, utama, pendamping))

    if target == 0:
        # Anomali kualitas data: target 0 tetapi ada 14 bidang terisi.
        for _ in range(10):
            tambah_bidang(desa_id, "terploting", utama, pendamping)
        for _ in range(4):
            tambah_bidang(desa_id, "terdigitasi", utama, pendamping)
        continue

    jumlah_terploting = round(target * rasio_ploting)
    sisa = target - jumlah_terploting
    jumlah_belum = round(sisa * rasio_belum)

    # Anomali kualitas data kedua: satu desa totalnya melebihi target.
    if nama == "Desa Kedungrejo":
        jumlah_belum += 10

    for _ in range(jumlah_terploting):
        tambah_bidang(desa_id, "terploting", utama, pendamping)
    for _ in range(jumlah_belum):
        tambah_bidang(desa_id, "terdigitasi", utama, pendamping)

cur.executemany("INSERT INTO desa VALUES (?, ?, ?, ?, ?, ?)", desa_rows)
cur.executemany("INSERT INTO bidang VALUES (?, ?, ?, ?, ?, ?)", bidang_rows)

# ---------------------------------------------------------------------------
# Anomali tanggal/status yang sengaja ditanam untuk query kualitas data
# ---------------------------------------------------------------------------
# 3 bidang terploting tanpa tanggal ploting.
cur.execute(
    """
    UPDATE bidang SET tanggal_ploting = NULL
    WHERE bidang_id IN (
        SELECT bidang_id FROM bidang WHERE status = 'terploting' ORDER BY bidang_id LIMIT 3
    )
    """
)
# 2 bidang tanggal plotingnya sebelum tanggal digitasi.
cur.execute(
    """
    UPDATE bidang
    SET tanggal_ploting = date(tanggal_digitasi, '-2 days')
    WHERE bidang_id IN (
        SELECT bidang_id FROM bidang
        WHERE status = 'terploting' AND tanggal_ploting IS NOT NULL
        ORDER BY bidang_id DESC LIMIT 2
    )
    """
)
# 2 bidang berstatus terdigitasi tetapi tanggal plotingnya terisi.
cur.execute(
    """
    UPDATE bidang SET tanggal_ploting = tanggal_digitasi
    WHERE bidang_id IN (
        SELECT bidang_id FROM bidang WHERE status = 'terdigitasi' ORDER BY bidang_id LIMIT 2
    )
    """
)

con.commit()

print("Database proyek siap:", DB)
print("Catatan: data sintetis untuk latihan/portofolio, bukan data ATR/BPN asli.")
for table in ("kecamatan", "desa", "bidang"):
    n = cur.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
    print(f"  {table}: {n} baris")

ringkasan = cur.execute(
    """
    SELECT
        (SELECT SUM(target_bidang) FROM desa),
        (SELECT COUNT(*) FROM bidang WHERE status = 'terploting'),
        (SELECT COUNT(*) FROM bidang)
    """
).fetchone()
print(f"  target total: {ringkasan[0]} bidang")
print(f"  terploting: {ringkasan[1]} bidang")
print(f"  total terdigitasi: {ringkasan[2]} bidang")

con.close()
print("\nLanjut: python jalankan_proyek.py")
