-- Day 25: Let It Snow
-- Safe to rerun: drops and recreates the day_25 schema.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-25/' :data '.dat'

DROP SCHEMA IF EXISTS day_25 CASCADE;
CREATE SCHEMA day_25;

-- The puzzle input is a sentence containing the requested coordinate; the
-- example uses the same "row N, column M" phrase.
CREATE TABLE day_25.raw (
    instruction text NOT NULL
);

COPY day_25.raw (instruction) FROM :'input_path';

-- Extract the coordinate from either the full input sentence or the example.
CREATE VIEW day_25.target AS
SELECT
    (coordinate.parts)[1]::integer AS row_number,
    (coordinate.parts)[2]::integer AS column_number
FROM (
    SELECT regexp_match(instruction, 'row ([0-9]+), column ([0-9]+)') AS parts
    FROM day_25.raw
) AS coordinate;
