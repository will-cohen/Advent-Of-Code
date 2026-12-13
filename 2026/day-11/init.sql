-- Day 11: Sprawling Warehouse
-- Reload the example with: make init YEAR=2026 DAY=11 DATA=example

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-11/' :data '.dat'

DROP SCHEMA IF EXISTS day_11 CASCADE;
CREATE SCHEMA day_11;

-- One line per instruction of the logistics software.
CREATE TABLE day_11.raw (
    line_no   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line_text text NOT NULL CHECK (
        line_text ~ '^acc = (acc \+ -?[0-9]+|-?[0-9]+ - acc)( if acc [<>] -?[0-9]+)?$'
    )
);

COPY day_11.raw (line_text) FROM :'input_path';

-- One row per instruction, in the order they run. An instruction either adds
-- x to the accumulator ('+') or subtracts the accumulator from x ('-'). When
-- it has a condition, it only runs if the accumulator is below ('<') or above
-- ('>') the limit; otherwise both condition columns are NULL.
--
-- The values in the input reach about 10^14, and there are fewer than 200
-- instructions, so the accumulator always fits in a bigint.
CREATE TABLE day_11.instructions (
    instr_no  integer PRIMARY KEY,
    op        text    NOT NULL CHECK (op IN ('+', '-')),
    x         bigint  NOT NULL,
    condition text    CHECK (condition IN ('<', '>')),
    limit_val bigint,
    CHECK ((condition IS NULL) = (limit_val IS NULL))
);

INSERT INTO day_11.instructions (instr_no, op, x, condition, limit_val)
SELECT
    raw.line_no,
    CASE WHEN parts[1] IS NOT NULL THEN '+' ELSE '-' END,
    coalesce(parts[1], parts[2])::bigint,
    parts[3],
    parts[4]::bigint
FROM day_11.raw AS raw
CROSS JOIN LATERAL regexp_match(
    raw.line_text,
    '^acc = (?:acc \+ (-?[0-9]+)|(-?[0-9]+) - acc)(?: if acc ([<>]) (-?[0-9]+))?$'
) AS parts;

-- Run the program on a starting accumulator value, top to bottom, and
-- return what the accumulator holds afterwards.
CREATE FUNCTION day_11.run(start_acc bigint) RETURNS bigint
LANGUAGE sql STABLE
AS $$
    WITH RECURSIVE exec(instr_no, acc) AS (
        SELECT 0, start_acc

        UNION ALL

        SELECT
            instr.instr_no,
            CASE
                WHEN instr.condition = '<' AND NOT exec.acc < instr.limit_val THEN exec.acc
                WHEN instr.condition = '>' AND NOT exec.acc > instr.limit_val THEN exec.acc
                WHEN instr.op = '+' THEN exec.acc + instr.x
                ELSE instr.x - exec.acc
            END
        FROM exec
        JOIN day_11.instructions AS instr ON instr.instr_no = exec.instr_no + 1
    )
    SELECT acc
    FROM exec
    ORDER BY instr_no DESC
    LIMIT 1
$$;
