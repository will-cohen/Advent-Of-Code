-- Day 5: Doesn't He Have Intern-Elves For This?
-- Run with make init YEAR=2015 DAY=05 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-05/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_05 CASCADE;
CREATE SCHEMA day_05;

CREATE TABLE day_05.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    string text NOT NULL CHECK (string ~ '^[a-z]+$')
);

COPY day_05.raw (string) FROM :'input_path';
COMMIT;
