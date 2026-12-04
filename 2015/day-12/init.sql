-- Day 12: JSAbacusFramework.io
-- Run with make init YEAR=2015 DAY=12 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-12/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_12 CASCADE;
CREATE SCHEMA day_12;

-- Keep the JSON document in text form until the solutions parse it as jsonb.
CREATE TABLE day_12.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    document text NOT NULL
);

COPY day_12.raw (document) FROM :'input_path';

-- Parse once through a view so invalid JSON fails clearly during setup or solving.
CREATE VIEW day_12.documents AS
SELECT line_no, document::jsonb AS value
FROM day_12.raw;

-- The puzzle input is one complete JSON document.
DO $$
BEGIN
    IF (SELECT count(*) FROM day_12.raw) <> 1 THEN
        RAISE EXCEPTION 'day_12: input must contain exactly one JSON document';
    END IF;
END
$$;

COMMIT;
