-- Day 3: Perfectly Spherical Houses in a Vacuum
-- Run with make init YEAR=2015 DAY=03 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-03/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_03 CASCADE;
CREATE SCHEMA day_03;

CREATE TABLE day_03.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    directions text NOT NULL CHECK (directions ~ '^[<>^v]+$')
);

COPY day_03.raw (directions) FROM :'input_path';

CREATE VIEW day_03.moves AS
SELECT
    raw.line_no,
    step.position,
    step.direction,
    -- x grows to the east (>), y grows to the north (^).
    CASE step.direction WHEN '>' THEN 1 WHEN '<' THEN -1 ELSE 0 END AS dx,
    CASE step.direction WHEN '^' THEN 1 WHEN 'v' THEN -1 ELSE 0 END AS dy
FROM day_03.raw AS raw
-- LATERAL splits each line into characters; WITH ORDINALITY numbers them from 1.
CROSS JOIN LATERAL string_to_table(raw.directions, NULL) WITH ORDINALITY
    AS step(direction, position);
COMMIT;
