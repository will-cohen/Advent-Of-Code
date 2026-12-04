-- Day 6: Probably a Fire Hazard
-- Run with make init YEAR=2015 DAY=06 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-06/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_06 CASCADE;
CREATE SCHEMA day_06;

-- Keep the original instructions so malformed input can be reported explicitly.
CREATE TABLE day_06.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);

COPY day_06.raw (line) FROM :'input_path';

-- Store each instruction as an action and an inclusive rectangle.
CREATE TABLE day_06.instructions (
    instruction_no integer PRIMARY KEY,
    action text NOT NULL CHECK (action IN ('turn on', 'turn off', 'toggle')),
    x_start integer NOT NULL CHECK (x_start BETWEEN 0 AND 999),
    y_start integer NOT NULL CHECK (y_start BETWEEN 0 AND 999),
    x_end integer NOT NULL CHECK (x_end BETWEEN 0 AND 999),
    y_end integer NOT NULL CHECK (y_end BETWEEN 0 AND 999),
    CHECK (x_start <= x_end),
    CHECK (y_start <= y_end)
);

INSERT INTO day_06.instructions (
    instruction_no,
    action,
    x_start,
    y_start,
    x_end,
    y_end
)
SELECT
    raw.line_no,
    match.groups[1],
    match.groups[2]::integer,
    match.groups[3]::integer,
    match.groups[4]::integer,
    match.groups[5]::integer
FROM day_06.raw AS raw
CROSS JOIN LATERAL regexp_match(
    raw.line,
    '^(turn on|turn off|toggle) ([0-9]+),([0-9]+) through ([0-9]+),([0-9]+)$'
) AS match(groups);

-- Fail setup instead of silently ignoring any line that did not parse.
DO $$
BEGIN
    IF (SELECT count(*) FROM day_06.raw)
        <> (SELECT count(*) FROM day_06.instructions) THEN
        RAISE EXCEPTION 'day_06: some input lines did not match the expected format';
    END IF;
END
$$;

COMMIT;
