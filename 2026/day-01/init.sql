-- Day 1: Dusty Shed
-- Safe to rerun: drops and recreates the day_01 schema.
--
-- The psql variable :data selects the input file (without .dat), e.g.
--   make init YEAR=2026 DAY=01 DATA=example
-- It defaults to data-set when not provided.

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-01/' :data '.dat'

DROP SCHEMA IF EXISTS day_01 CASCADE;
CREATE SCHEMA day_01;

-- Each input line is the ID of one container; retain its input order.
CREATE TABLE day_01.raw (
    line_no int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_text text NOT NULL CHECK (id_text ~ '^[0-9]+$')
);

COPY day_01.raw (id_text) FROM :'input_path';

-- Parse each line into a numeric container ID.
CREATE VIEW day_01.containers AS
SELECT
    raw.line_no,
    raw.id_text::bigint AS id
FROM day_01.raw AS raw;

-- Start at 1; int8mul multiplies the running bigint product by each input ID.
CREATE AGGREGATE day_01.product(bigint) (
    SFUNC = pg_catalog.int8mul,
    STYPE = bigint,
    INITCOND = '1'
);
