-- Day 9: All in a Single Night
-- Run with make init YEAR=2015 DAY=09 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-09/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_09 CASCADE;
CREATE SCHEMA day_09;

-- Keep the source lines so the route distances can be parsed and validated.
CREATE TABLE day_09.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);

COPY day_09.raw (line) FROM :'input_path';

-- Parse each undirected distance into a row for each direction of travel.
CREATE VIEW day_09.distances AS
WITH matches AS (
    SELECT
        raw.line_no,
        regexp_match(raw.line, '^(\w+) to (\w+) = (\d+)$') AS m
    FROM day_09.raw AS raw
),
parsed_distances AS (
    SELECT
        line_no,
        m[1] AS from_city,
        m[2] AS to_city,
        m[3]::integer AS distance
    FROM matches
    WHERE m IS NOT NULL
)
SELECT from_city, to_city, distance
FROM parsed_distances
UNION ALL
SELECT to_city, from_city, distance
FROM parsed_distances;

-- Fail early if input lines are malformed or do not describe one complete graph.
DO $$
BEGIN
    IF (SELECT count(*) FROM day_09.raw) <>
       (SELECT count(*) FROM day_09.raw WHERE line ~ '^\w+ to \w+ = \d+$') THEN
        RAISE EXCEPTION 'day_09: some input lines did not match the expected format';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM day_09.raw
        WHERE split_part(line, ' to ', 1) = split_part(split_part(line, ' to ', 2), ' = ', 1)
    ) THEN
        RAISE EXCEPTION 'day_09: routes must connect two different locations';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM day_09.raw
        GROUP BY LEAST(
            split_part(line, ' to ', 1),
            split_part(split_part(line, ' to ', 2), ' = ', 1)
        ), GREATEST(
            split_part(line, ' to ', 1),
            split_part(split_part(line, ' to ', 2), ' = ', 1)
        )
        HAVING count(*) > 1
    ) THEN
        RAISE EXCEPTION 'day_09: each pair of locations must appear exactly once';
    END IF;

    IF (SELECT count(*) FROM day_09.raw) <>
       (SELECT count(*) * (count(*) - 1) / 2
        FROM (
            SELECT DISTINCT city
            FROM (
                SELECT from_city AS city FROM day_09.distances
                UNION
                SELECT to_city AS city FROM day_09.distances
            ) AS all_cities
        ) AS cities) THEN
        RAISE EXCEPTION 'day_09: input must include a distance for every pair of locations';
    END IF;
END
$$;

COMMIT;
