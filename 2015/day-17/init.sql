-- Day 17: No Such Thing as Too Much
-- Run with make init YEAR=2015 DAY=17 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-17/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_17 CASCADE;
CREATE SCHEMA day_17;

-- Preserve the raw capacities so invalid lines can be detected during initialization.
CREATE TABLE day_17.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);

COPY day_17.raw (line) FROM :'input_path';

-- Container identity matters even when two containers have the same capacity.
CREATE TABLE day_17.containers (
    container_id integer PRIMARY KEY,
    capacity integer NOT NULL CHECK (capacity > 0)
);

INSERT INTO day_17.containers (container_id, capacity)
SELECT line_no, line::integer
FROM day_17.raw
WHERE line ~ '^\d+$';

-- The example describes 25 liters; the actual puzzle asks for 150.
CREATE TABLE day_17.target (
    volume integer PRIMARY KEY CHECK (volume > 0)
);

INSERT INTO day_17.target (volume)
SELECT CASE WHEN :'data' = 'example' THEN 25 ELSE 150 END;

-- Reject malformed capacity lines rather than silently dropping a container.
DO $$
BEGIN
    IF (SELECT count(*) FROM day_17.raw)
        <> (SELECT count(*) FROM day_17.containers) THEN
        RAISE EXCEPTION 'day_17: some container capacities were not positive integers';
    END IF;
END
$$;

COMMIT;
