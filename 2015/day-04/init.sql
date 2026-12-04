-- Day 4: The Ideal Stocking Stuffer
-- Run with make init YEAR=2015 DAY=04 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-04/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_04 CASCADE;
CREATE SCHEMA day_04;

CREATE TABLE day_04.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    secret_key text NOT NULL CHECK (secret_key ~ '^[[:alnum:]]+$')
);

COPY day_04.raw (secret_key) FROM :'input_path';

DO $$
BEGIN
    IF (SELECT count(*) FROM day_04.raw) <> 1 THEN
        RAISE EXCEPTION 'day_04: expected exactly one secret key';
    END IF;
END
$$;
COMMIT;
