-- Day 1: Not Quite Lisp
-- Run with make init YEAR=2015 DAY=01 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-01/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_01 CASCADE;
CREATE SCHEMA day_01;

CREATE TABLE day_01.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    directions text NOT NULL CHECK (directions ~ '^[()]+$')
);

COPY day_01.raw (directions) FROM :'input_path';

CREATE VIEW day_01.instructions AS
SELECT
    raw.line_no,
    step.position,
    step.direction,
    CASE step.direction WHEN '(' THEN 1 WHEN ')' THEN -1 END AS floor_change
FROM day_01.raw AS raw
-- LATERAL splits each line into characters; WITH ORDINALITY numbers them from 1.
CROSS JOIN LATERAL string_to_table(raw.directions, NULL) WITH ORDINALITY
    AS step(direction, position);
COMMIT;
