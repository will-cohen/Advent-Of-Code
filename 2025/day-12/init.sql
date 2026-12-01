-- Day 12: Christmas Tree Farm
-- Safe to rerun: drops and recreates the day_12 schema.
--
-- The psql variable :data selects the input file (without .dat), e.g.
--   make init YEAR=2025 DAY=12 DATA=example
-- It defaults to data-set when not provided.

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2025/day-12/' :data '.dat'

DROP SCHEMA IF EXISTS day_12 CASCADE;
CREATE SCHEMA day_12;

-- Retain all input lines, including blank separators, in their original order.
CREATE TABLE day_12.raw (
    line_no   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line_text text NOT NULL CHECK (
        line_text = ''
        OR line_text ~ '^[0-9]+:$'
        OR line_text ~ '^[.#]+$'
        OR line_text ~ '^[0-9]+x[0-9]+: [0-9]+( [0-9]+)*$'
    )
);

COPY day_12.raw (line_text) FROM :'input_path';

-- Read each present's numeric index from its header.
CREATE VIEW day_12.shapes AS
SELECT
    raw.line_no AS header_line_no,
    split_part(raw.line_text, ':', 1)::integer AS shape_no
FROM day_12.raw AS raw
WHERE raw.line_text ~ '^[0-9]+:$';

-- Associate each grid row with the closest preceding shape header and retain
-- its top-to-bottom order.
CREATE VIEW day_12.shape_rows AS
SELECT
    shape.shape_no,
    raw.line_no,
    row_number() OVER (
        PARTITION BY shape.shape_no
        ORDER BY raw.line_no
    ) - 1 AS row_no,
    raw.line_text
FROM day_12.raw AS raw
CROSS JOIN LATERAL (
    SELECT shapes.shape_no
    FROM day_12.shapes AS shapes
    WHERE shapes.header_line_no < raw.line_no
    ORDER BY shapes.header_line_no DESC
    LIMIT 1
) AS shape
WHERE raw.line_text ~ '^[.#]+$';

-- Expand each grid row into zero-based columns, preserving both filled and
-- empty cells so a solution can reason about the complete shape.
CREATE VIEW day_12.shape_cells AS
SELECT
    shape_rows.shape_no,
    shape_rows.row_no,
    cells.column_no - 1 AS column_no,
    substring(shape_rows.line_text FROM cells.column_no FOR 1) = '#' AS is_filled
FROM day_12.shape_rows AS shape_rows
CROSS JOIN LATERAL generate_series(1, length(shape_rows.line_text)) AS cells(column_no);

-- Parse region dimensions and the ordered quantity list for each shape.
CREATE VIEW day_12.regions AS
SELECT
    raw.line_no AS region_no,
    split_part(split_part(raw.line_text, ': ', 1), 'x', 1)::integer AS width,
    split_part(split_part(raw.line_text, ': ', 1), 'x', 2)::integer AS height,
    string_to_array(split_part(raw.line_text, ': ', 2), ' ')::integer[] AS shape_quantities
FROM day_12.raw AS raw
WHERE raw.line_text ~ '^[0-9]+x[0-9]+:';

-- Turn each region's ordered quantity array into one row per requested shape.
CREATE VIEW day_12.region_requirements AS
SELECT
    regions.region_no,
    quantities.ordinality - 1 AS shape_no,
    quantities.quantity
FROM day_12.regions AS regions
CROSS JOIN LATERAL unnest(regions.shape_quantities)
    WITH ORDINALITY AS quantities(quantity, ordinality);
