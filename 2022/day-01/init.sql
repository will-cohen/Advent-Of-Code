-- Day 1: Calorie Counting
-- Safe to rerun: drops and recreates the day_01 schema.
--
-- The psql variable :data selects the input file (without .dat), e.g.
--   make init YEAR=2022 DAY=01 DATA=example
-- It defaults to data-set when not provided.

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2022/day-01/' :data '.dat'

DROP SCHEMA IF EXISTS day_01 CASCADE;
CREATE SCHEMA day_01;

-- Keep blank separator lines so the solutions can identify each Elf's group.
CREATE TABLE day_01.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    calories text
);

COPY day_01.raw (calories) FROM :'input_path';
