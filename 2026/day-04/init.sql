-- Day 4: Perilous Pier
-- Reload the example with: make init YEAR=2026 DAY=04 DATA=example

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-04/' :data '.dat'

DROP SCHEMA IF EXISTS day_04 CASCADE;
CREATE SCHEMA day_04;

CREATE TABLE day_04.barcodes (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    barcode text NOT NULL CHECK (barcode ~ '^[roygbv?]+$')
);

COPY day_04.barcodes (barcode) FROM :'input_path';
