-- TUGAS MANDIRI PRAK RABD PERTEMUAN 10
-- ==========================================================
-- DATASET PROYEK BASIS DATA ORGANISASI (LANJUTAN MODUL 9)
-- ==========================================================

-- 1. Bersihkan objek lama jika sudah ada di database proyek
DROP MATERIALIZED VIEW IF EXISTS mv_rekap_anggaran_departemen;
DROP VIEW IF EXISTS v_rekap_anggaran_departemen;
DROP TABLE IF EXISTS realisasi_anggaran, kegiatan, anggota, departemen CASCADE;

-- 2. Buat 4 tabel utama proyek organisasi
CREATE TABLE departemen (
    id_departemen VARCHAR(10) PRIMARY KEY,
    nama_departemen VARCHAR(100) NOT NULL
);

CREATE TABLE anggota (
    id_anggota VARCHAR(10) PRIMARY KEY,
    nama_anggota VARCHAR(100) NOT NULL,
    id_departemen VARCHAR(10) REFERENCES departemen(id_departemen)
);

CREATE TABLE kegiatan (
    id_kegiatan VARCHAR(10) PRIMARY KEY,
    nama_kegiatan VARCHAR(150) NOT NULL,
    id_departemen VARCHAR(10) REFERENCES departemen(id_departemen),
    id_pj VARCHAR(10) REFERENCES anggota(id_anggota),
    tanggal_kegiatan DATE NOT NULL
);

CREATE TABLE realisasi_anggaran (
    id_realisasi SERIAL PRIMARY KEY,
    id_kegiatan VARCHAR(10) REFERENCES kegiatan(id_kegiatan),
    kategori_pengeluaran VARCHAR(50) NOT NULL,
    nominal NUMERIC(12,2) NOT NULL,
    tanggal_transaksi DATE NOT NULL
);

-- 3. Isi 5 data departemen
INSERT INTO departemen (id_departemen, nama_departemen) VALUES
('D001', 'Teknologi Informasi'),
('D002', 'Hubungan Masyarakat'),
('D003', 'Keuangan dan Administrasi'),
('D004', 'Pengembangan SDM'),
('D005', 'Kewirausahaan');

-- 4. Isi 50 data anggota
INSERT INTO anggota (id_anggota, nama_anggota, id_departemen)
SELECT
    'A' || LPAD(i::text, 4, '0'),
    'Anggota Organisasi ' || i,
    'D00' || ((i % 5) + 1)
FROM generate_series(1, 50) AS i;

-- 5. Isi 2.000 data kegiatan
INSERT INTO kegiatan (id_kegiatan, nama_kegiatan, id_departemen, id_pj, tanggal_kegiatan)
SELECT
    'K' || LPAD(i::text, 4, '0'),
    'Program Kerja Ke-' || i,
    'D00' || ((i % 5) + 1),
    'A' || LPAD(((i % 50) + 1)::text, 4, '0'),
    CURRENT_DATE - (i % 365)
FROM generate_series(1, 2000) AS i;

-- 6. Isi 100.000 data transaksi realisasi anggaran
INSERT INTO realisasi_anggaran (id_kegiatan, kategori_pengeluaran, nominal, tanggal_transaksi)
SELECT
    'K' || LPAD(((i % 2000) + 1)::text, 4, '0'),
    CASE (i % 4)
        WHEN 0 THEN 'Konsumsi'
        WHEN 1 THEN 'Perlengkapan'
        WHEN 2 THEN 'Transportasi'
        ELSE 'Publikasi'
    END,
    50000.00 + ((i % 20) * 25000),
    CURRENT_DATE - (i % 365)
FROM generate_series(1, 100000) AS i;

-- 7. Buat Standard View utama (4 tabel JOIN + fungsi agregasi)
CREATE OR REPLACE VIEW v_rekap_anggaran_departemen AS
SELECT 
    d.id_departemen,
    d.nama_departemen,
    r.kategori_pengeluaran,
    COUNT(r.id_realisasi) AS jumlah_transaksi,
    SUM(r.nominal) AS total_realisasi
FROM departemen d
JOIN kegiatan k ON d.id_departemen = k.id_departemen
JOIN anggota a ON k.id_pj = a.id_anggota
JOIN realisasi_anggaran r ON k.id_kegiatan = r.id_kegiatan
GROUP BY d.id_departemen, d.nama_departemen, r.kategori_pengeluaran;

-- 8. Perbarui statistik planner PostgreSQL
ANALYZE departemen;
ANALYZE anggota;
ANALYZE kegiatan;
ANALYZE realisasi_anggaran;

-- 9. Verifikasi jumlah baris dataset
SELECT
    (SELECT COUNT(*) FROM departemen) AS total_departemen,
    (SELECT COUNT(*) FROM anggota) AS total_anggota,
    (SELECT COUNT(*) FROM kegiatan) AS total_kegiatan,
    (SELECT COUNT(*) FROM realisasi_anggaran) AS total_realisasi;

-- 1: Execution plan awal pada Standard View
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM v_rekap_anggaran_departemen
WHERE nama_departemen = 'Teknologi Informasi';

-- 2: Bukti hasil data awal sebelum optimasi
SELECT *
FROM v_rekap_anggaran_departemen
WHERE nama_departemen = 'Teknologi Informasi'
ORDER BY kategori_pengeluaran;

-- 3: Pembuatan Materialized View untuk optimasi
DROP MATERIALIZED VIEW IF EXISTS mv_rekap_anggaran_departemen;

CREATE MATERIALIZED VIEW mv_rekap_anggaran_departemen AS
SELECT 
    d.id_departemen,
    d.nama_departemen,
    r.kategori_pengeluaran,
    COUNT(r.id_realisasi) AS jumlah_transaksi,
    SUM(r.nominal) AS total_realisasi
FROM departemen d
JOIN kegiatan k ON d.id_departemen = k.id_departemen
JOIN anggota a ON k.id_pj = a.id_anggota
JOIN realisasi_anggaran r ON k.id_kegiatan = r.id_kegiatan
GROUP BY d.id_departemen, d.nama_departemen, r.kategori_pengeluaran;

ANALYZE mv_rekap_anggaran_departemen;

-- 4: Execution plan sesudah optimasi pada Materialized View
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM mv_rekap_anggaran_departemen
WHERE nama_departemen = 'Teknologi Informasi';

-- 5: Bukti validasi kesetaraan hasil data akhir
SELECT *
FROM mv_rekap_anggaran_departemen
WHERE nama_departemen = 'Teknologi Informasi'
ORDER BY kategori_pengeluaran;