"""Jalankan semua query di analisis.sql ke proyek.db.

Pakai:
    python jalankan_proyek.py          # semua query
    python jalankan_proyek.py 4        # hanya query nomor 4
    python jalankan_proyek.py 4 9 10   # beberapa query tertentu
"""

import os
import re
import sqlite3
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DB = os.path.join(HERE, "proyek.db")
SQL_FILE = os.path.join(HERE, "analisis.sql")


def baca_query():
    with open(SQL_FILE, encoding="utf-8") as f:
        isi = f.read()

    # Pisahkan berdasarkan penanda: -- @query 01 Judul
    bagian = re.split(r"^--\s*@query\s+(\d+)\s+(.+)$", isi, flags=re.MULTILINE)
    # hasil split: [pembuka, nomor, judul, sql, nomor, judul, sql, ...]
    queries = []
    for i in range(1, len(bagian), 3):
        nomor = int(bagian[i])
        judul = bagian[i + 1].strip()
        sql = bagian[i + 2].strip()
        # Buang komentar lepas di awal blok, sisakan SQL-nya saja.
        sql = "\n".join(
            baris for baris in sql.splitlines() if not baris.strip().startswith("--")
        ).strip()
        if sql:
            queries.append((nomor, judul, sql))
    return queries


def tampilkan(cur):
    cols = [d[0] for d in cur.description]
    rows = cur.fetchall()
    widths = [
        max(len(str(c)), *(len(str(r[i])) for r in rows)) if rows else len(str(c))
        for i, c in enumerate(cols)
    ]
    print(" | ".join(str(c).ljust(widths[i]) for i, c in enumerate(cols)))
    print("-+-".join("-" * w for w in widths))
    for r in rows:
        print(" | ".join(str(v).ljust(widths[i]) for i, v in enumerate(r)))
    print(f"({len(rows)} baris)")
    return rows


def main():
    if not os.path.exists(DB):
        raise SystemExit("proyek.db belum ada. Jalankan dulu: python setup_proyek_sql.py")

    dipilih = {int(a) for a in sys.argv[1:]} if len(sys.argv) > 1 else None
    queries = baca_query()
    if dipilih:
        queries = [q for q in queries if q[0] in dipilih]
        if not queries:
            raise SystemExit(f"Tidak ada query bernomor {sorted(dipilih)} di analisis.sql")

    con = sqlite3.connect(DB)
    for nomor, judul, sql in queries:
        print(f"\n=== Query {nomor:02d}: {judul} ===")
        tampilkan(con.execute(sql))
    con.close()


if __name__ == "__main__":
    main()
