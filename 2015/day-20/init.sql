-- Day 20: Infinite Elves and Infinite Houses.
-- Run with make init YEAR=2015 DAY=20 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-20/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_20 CASCADE;
CREATE SCHEMA day_20;
CREATE TABLE day_20.raw (line text NOT NULL);
COPY day_20.raw (line) FROM :'input_path';

CREATE TABLE day_20.target AS
SELECT line::bigint AS presents
FROM day_20.raw;

DO $$
BEGIN
    IF (SELECT count(*) FROM day_20.target) <> 1
       OR (SELECT presents FROM day_20.target) <= 0 THEN
        RAISE EXCEPTION 'day_20: expected one positive presents target';
    END IF;
END
$$;
COMMIT;
