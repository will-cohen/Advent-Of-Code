-- Day 19: Medicine for Rudolph.
-- Run with make init YEAR=2015 DAY=19 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-19/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_19 CASCADE;
CREATE SCHEMA day_19;

-- Keep the source lines to distinguish replacement rules from the target molecule.
CREATE TABLE day_19.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);
COPY day_19.raw (line) FROM :'input_path';

-- Parse each replacement and retain its original order.
CREATE TABLE day_19.replacements AS
SELECT line_no, match[1] AS source, match[2] AS replacement
FROM (
    SELECT line_no, regexp_match(line, '^(\w+) => (\w+)$') AS match
    FROM day_19.raw
) AS parsed
WHERE match IS NOT NULL;

-- The final nonempty line is the molecule being calibrated.
CREATE TABLE day_19.molecule AS
SELECT line AS molecule
FROM day_19.raw
WHERE line <> ''
ORDER BY line_no DESC
LIMIT 1;

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM day_19.replacements)
       OR NOT EXISTS (SELECT FROM day_19.molecule)
       OR (SELECT count(*) FROM day_19.raw WHERE line <> '') <>
          (SELECT count(*) FROM day_19.replacements) + 1 THEN
        RAISE EXCEPTION 'day_19: expected replacement rules followed by one molecule';
    END IF;
END
$$;
COMMIT;
