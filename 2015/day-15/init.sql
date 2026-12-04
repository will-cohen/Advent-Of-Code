-- Day 15: Science for Hungry People
-- Run with make init YEAR=2015 DAY=15 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-15/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_15 CASCADE;
CREATE SCHEMA day_15;

-- Keep the source lines so malformed ingredient descriptions can be reported.
CREATE TABLE day_15.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);

COPY day_15.raw (line) FROM :'input_path';

-- Store each ingredient's five per-teaspoon properties.
CREATE TABLE day_15.ingredients (
    ingredient_no integer PRIMARY KEY,
    name text NOT NULL,
    capacity integer NOT NULL,
    durability integer NOT NULL,
    flavor integer NOT NULL,
    texture integer NOT NULL,
    calories integer NOT NULL
);

INSERT INTO day_15.ingredients (
    ingredient_no, name, capacity, durability, flavor, texture, calories
)
SELECT
    raw.line_no,
    properties.captures[1],
    properties.captures[2]::integer,
    properties.captures[3]::integer,
    properties.captures[4]::integer,
    properties.captures[5]::integer,
    properties.captures[6]::integer
FROM day_15.raw AS raw
-- LATERAL applies the ingredient parser to each source line.
CROSS JOIN LATERAL regexp_match(
    raw.line,
    '^(\w+): capacity (-?\d+), durability (-?\d+), flavor (-?\d+), texture (-?\d+), calories (-?\d+)$'
) AS properties(captures);

-- Fail initialization instead of silently omitting an ingredient that did not parse.
DO $$
BEGIN
    IF (SELECT count(*) FROM day_15.raw)
        <> (SELECT count(*) FROM day_15.ingredients) THEN
        RAISE EXCEPTION 'day_15: some ingredient lines did not match the expected format';
    END IF;
END
$$;

COMMIT;
