-- Day 8: Matchsticks
-- Run with make init YEAR=2015 DAY=08 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-08/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_08 CASCADE;
CREATE SCHEMA day_08;

-- Keep each source literal as a row so both parts can count its characters.
CREATE TABLE day_08.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);

-- A control-character CSV quote keeps COPY from interpreting the puzzle's backslash escapes.
COPY day_08.raw (line)
FROM :'input_path'
WITH (FORMAT csv, DELIMITER E'\t', QUOTE E'\x01', ESCAPE E'\x01');

-- Reject malformed literals and unsupported escape sequences instead of miscounting them.
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM day_08.raw
        WHERE line !~ E'^"([^"\\\\]|\\\\("|\\\\|x[[:xdigit:]]{2}))*"$'
    ) THEN
        RAISE EXCEPTION 'day_08: input contains an invalid string literal';
    END IF;
END
$$;

COMMIT;
