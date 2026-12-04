-- Day 7: Some Assembly Required
-- Run with make init YEAR=2015 DAY=07 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-07/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_07 CASCADE;
CREATE SCHEMA day_07;

-- Keep the source lines so malformed circuit instructions can be reported explicitly.
CREATE TABLE day_07.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line text NOT NULL
);

COPY day_07.raw (line) FROM :'input_path';

-- Store each wire's single source as an operation and up to two operands.
CREATE TABLE day_07.instructions (
    instruction_no integer PRIMARY KEY,
    operation text NOT NULL CHECK (
        operation IN ('ASSIGN', 'NOT', 'AND', 'OR', 'LSHIFT', 'RSHIFT')
    ),
    operand_a text NOT NULL,
    operand_b text,
    output_wire text NOT NULL UNIQUE,
    CHECK (
        (operation IN ('ASSIGN', 'NOT') AND operand_b IS NULL)
        OR (operation IN ('AND', 'OR', 'LSHIFT', 'RSHIFT') AND operand_b IS NOT NULL)
    )
);

INSERT INTO day_07.instructions (
    instruction_no,
    operation,
    operand_a,
    operand_b,
    output_wire
)
SELECT
    raw.line_no,
    CASE
        WHEN match.groups[1] IS NOT NULL THEN 'NOT'
        WHEN match.groups[3] IS NOT NULL THEN match.groups[3]
        ELSE 'ASSIGN'
    END,
    match.groups[2],
    match.groups[4],
    match.groups[5]
FROM day_07.raw AS raw
CROSS JOIN LATERAL regexp_match(
    raw.line,
    '^(?:(NOT) )?([a-z]+|[0-9]+)(?: (AND|OR|LSHIFT|RSHIFT) ([a-z]+|[0-9]+))? -> ([a-z]+)$'
) AS match(groups);

-- Fail setup instead of silently ignoring any line that did not match the circuit format.
DO $$
BEGIN
    IF (SELECT count(*) FROM day_07.raw)
        <> (SELECT count(*) FROM day_07.instructions) THEN
        RAISE EXCEPTION 'day_07: some input lines did not match the expected format';
    END IF;
END
$$;

COMMIT;
