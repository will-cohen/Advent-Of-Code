-- Day 3: Foggy Forest
-- Reload the example with: make init YEAR=2026 DAY=03 DATA=example

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-03/' :data '.dat'

DROP SCHEMA IF EXISTS day_03 CASCADE;
CREATE SCHEMA day_03;

CREATE TABLE day_03.raw (
    row_no   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    row_text text NOT NULL CHECK (row_text ~ '^[.#]+$')
);

COPY day_03.raw (row_text) FROM :'input_path';

-- One-based coordinates start at the top left. The key supports corner lookups.
CREATE TABLE day_03.trees (
    row_no integer,
    col_no integer,
    PRIMARY KEY (row_no, col_no)
);

-- LATERAL lets the series use the current row's width; the cross join
-- pairs that row with each column position, including gaps between trees.
INSERT INTO day_03.trees (row_no, col_no)
SELECT raw.row_no, positions.col_no
FROM day_03.raw AS raw
CROSS JOIN LATERAL generate_series(1, char_length(raw.row_text)) AS positions(col_no)
WHERE substr(raw.row_text, positions.col_no, 1) = '#';
