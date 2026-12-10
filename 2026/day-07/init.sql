-- Day 7: Lava Flows
-- Reload the example with: make init YEAR=2026 DAY=07 DATA=example

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-07/' :data '.dat'

DROP SCHEMA IF EXISTS day_07 CASCADE;
CREATE SCHEMA day_07;

-- Each line is one of:
--   "X is at 123,456"
--   "Y is -2,+8 from X"
--   "Z is between X and Y"
CREATE TABLE day_07.raw (
    line_no   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line_text text NOT NULL CHECK (
        line_text ~ '^[A-Z]+ is (at -?[0-9]+,-?[0-9]+|[+-][0-9]+,[+-][0-9]+ from [A-Z]+|between [A-Z]+ and [A-Z]+)$'
    )
);

COPY day_07.raw (line_text) FROM :'input_path';

-- One row per instruction, parsed into its kind and operands. A location may
-- be described by more than one instruction, and an instruction may refer to
-- a location that is never described, so neither name is a key here.
-- Coordinates are numeric because a midpoint can fall between whole numbers.
CREATE TABLE day_07.instructions (
    line_no integer PRIMARY KEY REFERENCES day_07.raw,
    name    text    NOT NULL,
    kind    text    NOT NULL CHECK (kind IN ('at', 'offset', 'between')),
    x       numeric,          -- 'at': the coordinates; 'offset': the deltas
    y       numeric,
    ref_a   text,             -- 'offset': the origin; 'between': one end
    ref_b   text,             -- 'between': the other end
    CHECK (
        CASE kind
            WHEN 'at'      THEN x IS NOT NULL AND y IS NOT NULL AND ref_a IS NULL AND ref_b IS NULL
            WHEN 'offset'  THEN x IS NOT NULL AND y IS NOT NULL AND ref_a IS NOT NULL AND ref_b IS NULL
            WHEN 'between' THEN x IS NULL AND y IS NULL AND ref_a IS NOT NULL AND ref_b IS NOT NULL
        END
    )
);

INSERT INTO day_07.instructions (line_no, name, kind, x, y, ref_a, ref_b)
SELECT
    raw.line_no,
    m[1],
    CASE
        WHEN m[2] IS NOT NULL THEN 'at'
        WHEN m[4] IS NOT NULL THEN 'offset'
        ELSE 'between'
    END,
    coalesce(m[2], m[4])::numeric,
    coalesce(m[3], m[5])::numeric,
    coalesce(m[6], m[7]),
    m[8]
FROM day_07.raw AS raw
CROSS JOIN LATERAL regexp_match(
    raw.line_text,
    '^([A-Z]+) is (?:at (-?[0-9]+),(-?[0-9]+)|([+-][0-9]+),([+-][0-9]+) from ([A-Z]+)|between ([A-Z]+) and ([A-Z]+))$'
) AS m;

CREATE INDEX ON day_07.instructions (ref_a);
CREATE INDEX ON day_07.instructions (ref_b);
