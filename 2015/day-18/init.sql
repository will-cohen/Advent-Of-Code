-- Day 18: Like a GIF For Your Yard
-- Run with make init YEAR=2015 DAY=18 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-18/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_18 CASCADE;
CREATE SCHEMA day_18;

-- Preserve each initial row exactly as it appears in the input.
CREATE TABLE day_18.raw (
    row_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);

COPY day_18.raw (line) FROM :'input_path';

-- Choose the canonical example's demonstrated step counts or the puzzle's 100 steps.
CREATE TABLE day_18.configuration (
    width integer NOT NULL,
    height integer NOT NULL,
    part1_steps integer NOT NULL,
    part2_steps integer NOT NULL
);

INSERT INTO day_18.configuration (width, height, part1_steps, part2_steps)
SELECT
    max(length(line)),
    count(*)::integer,
    CASE WHEN :'data' = 'example' THEN 4 ELSE 100 END,
    CASE WHEN :'data' = 'example' THEN 5 ELSE 100 END
FROM day_18.raw;

-- Validate the grid dimensions and permitted light symbols.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM day_18.raw) THEN
        RAISE EXCEPTION 'day_18: the light grid is empty';
    END IF;
    IF EXISTS (SELECT 1 FROM day_18.raw WHERE line !~ '^[.#]+$') THEN
        RAISE EXCEPTION 'day_18: grid rows may contain only # and .';
    END IF;
    IF (SELECT count(DISTINCT length(line)) FROM day_18.raw) <> 1
       OR (SELECT max(length(line)) FROM day_18.raw)
            <> (SELECT count(*) FROM day_18.raw) THEN
        RAISE EXCEPTION 'day_18: the light grid must be square';
    END IF;
END
$$;

COMMIT;
