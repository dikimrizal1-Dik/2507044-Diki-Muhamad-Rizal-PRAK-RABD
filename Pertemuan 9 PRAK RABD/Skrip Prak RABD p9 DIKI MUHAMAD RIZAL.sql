-- TUGAS PERTEMUAN 9 RABD
-- ==========================================================
-- 1. PERSIAPAN SKEMA BASIS DATA KEGIATAN & ANGGARAN ORGANISASI
-- ==========================================================
DROP MATERIALIZED VIEW IF EXISTS mv_rekap_anggaran_departemen;
DROP VIEW IF EXISTS v_rekap_anggaran_departemen;
DROP TABLE IF EXISTS realisasi_anggaran, kegiatan, anggota, departemen CASCADE;

CREATE TABLE departemen (
    id_departemen VARCHAR(10) PRIMARY KEY,
    nama_departemen VARCHAR(60) NOT NULL,
    pagu_tahunan NUMERIC(14,2) NOT NULL
);

CREATE TABLE anggota (
    id_anggota VARCHAR(10) PRIMARY KEY,
    id_departemen VARCHAR(10) REFERENCES departemen(id_departemen),
    nama_anggota VARCHAR(100) NOT NULL,
    jabatan VARCHAR(50) NOT NULL
);

CREATE TABLE kegiatan (
    id_kegiatan VARCHAR(10) PRIMARY KEY,
    id_departemen VARCHAR(10) REFERENCES departemen(id_departemen),
    id_pj VARCHAR(10) REFERENCES anggota(id_anggota),
    nama_kegiatan VARCHAR(120) NOT NULL,
    status_kegiatan VARCHAR(20) NOT NULL
);

CREATE TABLE realisasi_anggaran (
    id_realisasi SERIAL PRIMARY KEY,
    id_kegiatan VARCHAR(10) REFERENCES kegiatan(id_kegiatan),
    kategori_pengeluaran VARCHAR(40) NOT NULL,
    nominal NUMERIC(12,2) NOT NULL,
    tanggal_transaksi DATE NOT NULL
);

-- ==========================================================
-- 2. GENERATE DATA SIMULASI (2.000 KEGIATAN & 100.000 TRANSAKSI)
-- ==========================================================
INSERT INTO departemen (id_departemen, nama_departemen, pagu_tahunan) VALUES
('DEP01', 'Pendidikan dan Penalaran', 50000000),
('DEP02', 'Pengabdian Masyarakat', 45000000),
('DEP03', 'Minat dan Bakat', 40000000),
('DEP04', 'Komunikasi dan Informasi', 35000000),
('DEP05', 'Kewirausahaan', 30000000);

INSERT INTO anggota (id_anggota, id_departemen, nama_anggota, jabatan)
SELECT 
    'AGT' || LPAD(i::text, 3, '0'),
    'DEP0' || ((i % 5) + 1),
    'Pengurus ' || i,
    CASE WHEN i % 10 = 0 THEN 'Ketua Pelaksana' ELSE 'Staf Bidang' END
FROM generate_series(1, 100) AS i;

INSERT INTO kegiatan (id_kegiatan, id_departemen, id_pj, nama_kegiatan, status_kegiatan)
SELECT 
    'KEG' || LPAD(i::text, 4, '0'),
    'DEP0' || ((i % 5) + 1),
    'AGT' || LPAD(((i % 100) + 1)::text, 3, '0'),
    'Program Kerja ' || i,
    CASE WHEN i % 4 = 0 THEN 'Berjalan' ELSE 'Selesai' END
FROM generate_series(1, 2000) AS i;

INSERT INTO realisasi_anggaran (id_kegiatan, kategori_pengeluaran, nominal, tanggal_transaksi)
SELECT 
    'KEG' || LPAD(((i % 2000) + 1)::text, 4, '0'),
    CASE (i % 4)
        WHEN 0 THEN 'Konsumsi'
        WHEN 1 THEN 'Perlengkapan'
        WHEN 2 THEN 'Publikasi'
        ELSE 'Transportasi'
    END,
    50000 + ((i % 20) * 25000),
    CURRENT_DATE - (i % 365)
FROM generate_series(1, 100000) AS i;

ANALYZE departemen;
ANALYZE anggota;
ANALYZE kegiatan;
ANALYZE realisasi_anggaran;

-- ==========================================================
-- 3. STANDARD VIEW & BASELINE KINERJA (SCREENSHOT 1)
-- ==========================================================
CREATE VIEW v_rekap_anggaran_departemen AS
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

-- Ubah panel hasil ke tab "Text" lalu screenshot sebagai BASELINE
EXPLAIN ANALYZE
SELECT * FROM v_rekap_anggaran_departemen WHERE nama_departemen = 'Pendidikan dan Penalaran';

-- ==========================================================
-- 4. MATERIALIZED VIEW & INDEX (SCREENSHOT 2)
-- ==========================================================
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

CREATE INDEX idx_mv_rekap_dept ON mv_rekap_anggaran_departemen(nama_departemen);
ANALYZE mv_rekap_anggaran_departemen;

-- Screenshot hasil ini sebagai SESUDAH OPTIMASI
EXPLAIN ANALYZE
SELECT * FROM mv_rekap_anggaran_departemen WHERE nama_departemen = 'Pendidikan dan Penalaran';