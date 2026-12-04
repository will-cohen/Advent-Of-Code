-- Day 13: Knights of the Dinner Table
-- Run with make init YEAR=2015 DAY=13 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-13/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_13 CASCADE;
CREATE SCHEMA day_13;

-- Preserve the original happiness statements for validation and parsing.
CREATE TABLE day_13.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);

COPY day_13.raw (line) FROM :'input_path';

-- Parse each directed happiness change into a signed integer.
CREATE VIEW day_13.happiness AS
WITH
-- Extract the guest names, gain/loss word, and magnitude from each sentence.
matches AS (
    SELECT
        raw.line_no,
        regexp_match(
            raw.line,
            '^(\w+) would (gain|lose) (\d+) happiness units by sitting next to (\w+)\.$'
        ) AS match
    FROM day_13.raw AS raw
),
-- Convert losses to negative values while retaining gains as positive values.
parsed_happiness AS (
    SELECT
        line_no,
        match[1] AS guest,
        match[4] AS neighbor,
        CASE WHEN match[2] = 'lose' THEN -1 ELSE 1 END * match[3]::integer AS change
    FROM matches
    WHERE match IS NOT NULL
)
SELECT guest, neighbor, change
FROM parsed_happiness;

-- Require one directed entry for every distinct guest pair.
DO $$
DECLARE
    guest_total integer;
BEGIN
    IF (SELECT count(*) FROM day_13.raw) <>
       (SELECT count(*) FROM day_13.happiness) THEN
        RAISE EXCEPTION 'day_13: some input lines did not match the expected format';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM day_13.happiness
        WHERE guest = neighbor
    ) THEN
        RAISE EXCEPTION 'day_13: guests cannot sit next to themselves';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM day_13.happiness
        GROUP BY guest, neighbor
        HAVING count(*) > 1
    ) THEN
        RAISE EXCEPTION 'day_13: each directed guest pair must appear once';
    END IF;

    SELECT count(DISTINCT guest) INTO guest_total
    FROM day_13.happiness;

    IF (SELECT count(*) FROM day_13.happiness) <> guest_total * (guest_total - 1) THEN
        RAISE EXCEPTION 'day_13: input must include every directed guest pair';
    END IF;
END
$$;

COMMIT;
