-- Day 10: Elves Look, Elves Say
-- Run with make init YEAR=2015 DAY=10 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-10/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_10 CASCADE;
CREATE SCHEMA day_10;

-- Keep the starting sequence as text so leading and repeated digits are preserved.
CREATE TABLE day_10.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sequence text NOT NULL CHECK (sequence ~ '^[0-9]+$')
);

COPY day_10.raw (sequence) FROM :'input_path';

-- Replace each maximal run of one digit by its length followed by that digit.
CREATE FUNCTION day_10.next_sequence(sequence text)
RETURNS text
LANGUAGE sql
IMMUTABLE
STRICT
AS $$
    WITH
    -- Match maximal runs directly with digit-specific alternatives; avoiding
    -- backreferences keeps the regex linear on the large later-round strings.
    digit_runs AS (
        SELECT
            matches.match[1] AS run,
            left(matches.match[1], 1) AS digit
        FROM regexp_matches(
            sequence,
            '([1]+|[2]+|[3]+|[0]+|[4]+|[5]+|[6]+|[7]+|[8]+|[9]+)',
            'g'
        ) AS matches(match)
    )
    -- regexp_matches emits global matches in source order; aggregate that stream
    -- directly to avoid sorting millions of runs during the later iterations.
    SELECT string_agg(length(run)::text || digit, '')
    FROM digit_runs;
$$;

-- Require exactly one starting sequence; all iterations depend on that single value.
DO $$
BEGIN
    IF (SELECT count(*) FROM day_10.raw) <> 1 THEN
        RAISE EXCEPTION 'day_10: input must contain exactly one starting sequence';
    END IF;
END
$$;

COMMIT;
