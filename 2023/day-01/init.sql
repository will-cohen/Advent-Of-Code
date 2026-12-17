-- Day 1: Trebuchet?!
-- Safe to rerun: drops and recreates the day_01 schema.
--
-- The psql variable :data selects the input file (without .dat), e.g.
--   make init YEAR=2023 DAY=01 DATA=example
-- It defaults to data-set when not provided.

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2023/day-01/' :data '.dat'

DROP SCHEMA IF EXISTS day_01 CASCADE;
CREATE SCHEMA day_01;

-- Keep each calibration line intact; each part applies its own digit rules.
CREATE TABLE day_01.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    calibration text NOT NULL CHECK (calibration <> '')
);

COPY day_01.raw (calibration) FROM :'input_path';
