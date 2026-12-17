-- Day 1: Historian Hysteria
-- Safe to rerun: drops and recreates the day_01 schema.
--
-- The psql variable :data selects the input file (without .dat), e.g.
--   make init YEAR=2024 DAY=01 DATA=example
-- It defaults to data-set when not provided.

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2024/day-01/' :data '.dat'

DROP SCHEMA IF EXISTS day_01 CASCADE;
CREATE SCHEMA day_01;

-- Keep each input line intact; the view below extracts its two location IDs.
CREATE TABLE day_01.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ids     text NOT NULL CHECK (
        ids ~ '^[[:space:]]*[0-9]+[[:space:]]+[0-9]+[[:space:]]*$'
    )
);

COPY day_01.raw (ids) FROM :'input_path';

-- Extract the left and right IDs from the validated whitespace-separated line.
CREATE VIEW day_01.location_lists AS
SELECT
    line_no,
    (regexp_match(ids, '^[[:space:]]*([0-9]+)[[:space:]]+([0-9]+)[[:space:]]*$'))[1]::bigint
        AS left_id,
    (regexp_match(ids, '^[[:space:]]*([0-9]+)[[:space:]]+([0-9]+)[[:space:]]*$'))[2]::bigint
        AS right_id
FROM day_01.raw;
