-- Day 2: I Was Told There Would Be No Math
-- Run with make init YEAR=2015 DAY=02 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-02/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_02 CASCADE;
CREATE SCHEMA day_02;

CREATE TABLE day_02.presents (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    length integer NOT NULL CHECK (length > 0),
    width integer NOT NULL CHECK (width > 0),
    height integer NOT NULL CHECK (height > 0)
);

-- Text-mode COPY reserves 'x' for hex escapes; CSV mode allows it as a delimiter.
COPY day_02.presents (length, width, height)
FROM :'input_path' WITH (FORMAT csv, DELIMITER 'x');
COMMIT;
