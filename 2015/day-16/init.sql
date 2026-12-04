-- Day 16: Aunt Sue
-- Run with make init YEAR=2015 DAY=16 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-16/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_16 CASCADE;
CREATE SCHEMA day_16;

-- Keep the original lines as a source for the Sue numbers and reported properties.
CREATE TABLE day_16.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);

COPY day_16.raw (line) FROM :'input_path';

-- One row per Sue; line order is the Sue number in the puzzle input.
CREATE TABLE day_16.sues (
    sue_no integer PRIMARY KEY
);

INSERT INTO day_16.sues (sue_no)
SELECT line_no
FROM day_16.raw
WHERE line ~ '^Sue \d+:';

-- Store each remembered property as a row, leaving unreported properties unknown.
CREATE TABLE day_16.attributes (
    sue_no integer NOT NULL REFERENCES day_16.sues (sue_no),
    property text NOT NULL,
    value integer NOT NULL,
    PRIMARY KEY (sue_no, property)
);

INSERT INTO day_16.attributes (sue_no, property, value)
SELECT
    raw.line_no,
    attribute.captures[1],
    attribute.captures[2]::integer
FROM day_16.raw AS raw
-- LATERAL evaluates the global regex for each input line and emits all property matches.
CROSS JOIN LATERAL regexp_matches(raw.line, '(\w+): (\d+)', 'g')
    AS attribute(captures);

-- The MFCSAM reference values supplied by the puzzle statement.
CREATE TABLE day_16.reference_properties (
    property text PRIMARY KEY,
    value integer NOT NULL
);

INSERT INTO day_16.reference_properties (property, value) VALUES
    ('children', 3),
    ('cats', 7),
    ('samoyeds', 2),
    ('pomeranians', 3),
    ('akitas', 0),
    ('vizslas', 0),
    ('goldfish', 5),
    ('trees', 3),
    ('cars', 2),
    ('perfumes', 1);

-- Reject malformed lines and any line with an unknown compound.
DO $$
BEGIN
    IF (SELECT count(*) FROM day_16.raw) <> (SELECT count(*) FROM day_16.sues) THEN
        RAISE EXCEPTION 'day_16: some lines did not contain a Sue number';
    END IF;
    IF EXISTS (
        SELECT 1
        FROM day_16.attributes AS attribute
        LEFT JOIN day_16.reference_properties AS reference USING (property)
        WHERE reference.property IS NULL
    ) THEN
        RAISE EXCEPTION 'day_16: an input line contains an unknown property';
    END IF;
END
$$;

COMMIT;
