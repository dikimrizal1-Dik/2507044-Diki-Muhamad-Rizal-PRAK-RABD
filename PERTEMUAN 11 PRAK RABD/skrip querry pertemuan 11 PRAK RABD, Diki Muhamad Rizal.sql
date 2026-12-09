-- Cek jumlah data (harus 5, 5000, 100000)
SELECT
    (SELECT COUNT(*) FROM branch) AS total_cabang,
    (SELECT COUNT(*) FROM property_for_rent) AS total_properti,
    (SELECT COUNT(*) FROM lease) AS total_transaksi;

-- Perbarui statistik planner
ANALYZE branch;
ANALYZE property_for_rent;
ANALYZE lease;

EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM v_rekap_cabang
WHERE city = 'London';

SELECT *
FROM v_rekap_cabang
WHERE city = 'London'
ORDER BY branch_no, type;


-- 3a. Buat view optimasi
CREATE OR REPLACE VIEW v_rekap_cabang_opt AS
WITH rekap_lease AS (
    SELECT
        property_no,
        COUNT(*) AS total_transaksi,
        SUM(rent_paid) AS total_pendapatan
    FROM lease
    GROUP BY property_no
)
SELECT
    b.branch_no,
    b.city,
    p.type,
    SUM(rl.total_transaksi) AS total_transaksi,
    SUM(rl.total_pendapatan) AS total_pendapatan
FROM branch b
JOIN property_for_rent p
    ON b.branch_no = p.branch_no
JOIN rekap_lease rl
    ON p.property_no = rl.property_no
GROUP BY
    b.branch_no,
    b.city,
    p.type;

-- 3b. Cek execution plan setelah optimasi
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM v_rekap_cabang_opt
WHERE city = 'London';


SELECT *
FROM v_rekap_cabang
WHERE city = 'London'
ORDER BY branch_no, type;

SELECT *
FROM v_rekap_cabang_opt
WHERE city = 'London'
ORDER BY branch_no, type;

(
    SELECT *
    FROM v_rekap_cabang
    WHERE city = 'London'
    EXCEPT ALL
    SELECT *
    FROM v_rekap_cabang_opt
    WHERE city = 'London'
)
UNION ALL
(
    SELECT *
    FROM v_rekap_cabang_opt
    WHERE city = 'London'
    EXCEPT ALL
    SELECT *
    FROM v_rekap_cabang
    WHERE city = 'London'
);



EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM v_rekap_cabang
WHERE city = 'London';

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM v_rekap_cabang_opt
WHERE city = 'London';

-- Tugas Terstruktur pertemuan 11

EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM v_rekap_anggaran_departemen
WHERE nama_departemen = 'Teknologi Informasi';


REFRESH MATERIALIZED VIEW mv_rekap_anggaran_departemen;


EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM mv_rekap_anggaran_departemen
WHERE nama_departemen = 'Teknologi Informasi';


(
    SELECT *
    FROM v_rekap_anggaran_departemen
    WHERE nama_departemen = 'Teknologi Informasi'
    EXCEPT ALL
    SELECT *
    FROM mv_rekap_anggaran_departemen
    WHERE nama_departemen = 'Teknologi Informasi'
)
UNION ALL
(
    SELECT *
    FROM mv_rekap_anggaran_departemen
    WHERE nama_departemen = 'Teknologi Informasi'
    EXCEPT ALL
    SELECT *
    FROM v_rekap_anggaran_departemen
    WHERE nama_departemen = 'Teknologi Informasi'
);


SELECT *
FROM v_rekap_anggaran_departemen
WHERE nama_departemen = 'Teknologi Informasi';

SELECT *
FROM mv_rekap_anggaran_departemen
WHERE nama_departemen = 'Teknologi Informasi';