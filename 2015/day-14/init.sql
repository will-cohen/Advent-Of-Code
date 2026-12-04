-- Day 14: Reindeer Olympics
-- Run with make init YEAR=2015 DAY=14 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-14/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_14 CASCADE;
CREATE SCHEMA day_14;

-- Raw lines exactly as they appear in the puzzle input.
CREATE TABLE day_14.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);

COPY day_14.raw (line) FROM :'input_path';

-- One row per reindeer, with the numbers pulled out of the sentence.
CREATE VIEW day_14.reindeer AS
WITH matches AS (
    -- regexp_match returns the capture groups of the first match as a text[]:
    -- {name, speed, fly_time, rest_time}.
    SELECT
        raw.line_no,
        regexp_match(
            raw.line,
            '^(\w+) can fly (\d+) km/s for (\d+) seconds, but then must rest for (\d+) seconds\.$'
        ) AS m
    FROM day_14.raw AS raw
)
SELECT
    line_no,
    m[1] AS name,
    m[2]::integer AS speed_km_s,
    m[3]::integer AS fly_seconds,
    m[4]::integer AS rest_seconds
FROM matches
-- Unparsable lines yield NULL; the guard below turns that into an error.
WHERE m IS NOT NULL;

-- Guard: every input line must have parsed into a reindeer.
DO $$
BEGIN
    IF (SELECT count(*) FROM day_14.raw) <> (SELECT count(*) FROM day_14.reindeer) THEN
        RAISE EXCEPTION 'day_14: some input lines did not match the expected format';
    END IF;
END
$$;
COMMIT;
