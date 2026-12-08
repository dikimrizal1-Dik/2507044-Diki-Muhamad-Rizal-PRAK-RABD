-- 1. Cek jumlah data awal
SELECT
  (SELECT COUNT(*) FROM branch) AS total_cabang,
  (SELECT COUNT(*) FROM property_for_rent) AS total_properti,
  (SELECT COUNT(*) FROM lease) AS total_transaksi;

-- 2. Buat ulang Standard View kalau belum ada di database
CREATE OR REPLACE VIEW v_rekap_cabang AS
SELECT
  b.branch_no,
  b.city,
  p.type,
  COUNT(l.lease_no) AS total_transaksi,
  SUM(l.rent_paid) AS total_pendapatan
FROM branch b
JOIN property_for_rent p ON p.branch_no = b.branch_no
JOIN lease l ON l.property_no = p.property_no
GROUP BY b.branch_no, b.city, p.type;

-- 3. Perbarui statistik tabel sebelum ambil baseline
ANALYZE branch;
ANALYZE property_for_rent;
ANALYZE lease;


-- 1. Cek execution plan awal (screenshot bagian ini)
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM v_rekap_cabang
WHERE city = 'London';

-- 2. Simpan hasil datanya buat bukti validasi akhir
SELECT *
FROM v_rekap_cabang
WHERE city = 'London'
ORDER BY branch_no, type;

-- OPSI A: Pakai Materialized View biar hasil agregasi disimpan secara fisik
DROP MATERIALIZED VIEW IF EXISTS mv_rekap_cabang;

CREATE MATERIALIZED VIEW mv_rekap_cabang AS
SELECT
  b.branch_no,
  b.city,
  p.type,
  COUNT(l.lease_no) AS total_transaksi,
  SUM(l.rent_paid) AS total_pendapatan
FROM branch b
JOIN property_for_rent p ON p.branch_no = b.branch_no
JOIN lease l ON l.property_no = p.property_no
GROUP BY b.branch_no, b.city, p.type;

ANALYZE mv_rekap_cabang;


-- OPSI B: Tambah indeks di kolom filter city sesuai contoh modul
CREATE INDEX IF NOT EXISTS idx_branch_city
ON branch(city);

ANALYZE branch;


-- Kalau pakai OPSI A (Materialized View):
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM mv_rekap_cabang
WHERE city = 'London';

SELECT *
FROM mv_rekap_cabang
WHERE city = 'London'
ORDER BY branch_no, type;

-- Kalau pakai OPSI B (Index pada branch.city):
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM v_rekap_cabang
WHERE city = 'London';

SELECT *
FROM v_rekap_cabang
WHERE city = 'London'
ORDER BY branch_no, type;