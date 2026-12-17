-- Day 2: Red-Nosed Reports
-- Safe to rerun: drops and recreates the day_02 schema.
--
-- The psql variable :data selects the input file (without .dat), e.g.
--   make init YEAR=2024 DAY=02 DATA=example
-- It defaults to data-set when not provided.

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2024/day-02/' :data '.dat'

DROP SCHEMA IF EXISTS day_02 CASCADE;
CREATE SCHEMA day_02;

-- Each input line is one whitespace-separated report of non-negative levels.
CREATE TABLE day_02.raw (
    report_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    levels    text NOT NULL CHECK (
        levels ~ '^[[:space:]]*[0-9]+([[:space:]]+[0-9]+)*[[:space:]]*$'
    )
);

COPY day_02.raw (levels) FROM :'input_path';

-- Split each report into ordered numeric levels for the solution queries.
CREATE VIEW day_02.levels AS
SELECT
    raw.report_id,
    input_levels.position,
    input_levels.level_text::bigint AS level
FROM day_02.raw
CROSS JOIN LATERAL regexp_split_to_table(
    btrim(raw.levels),
    '[[:space:]]+'
) WITH ORDINALITY AS input_levels(level_text, position);
