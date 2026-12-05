-- Day 5: Rhythmic Factory
-- Reload the example with: make init YEAR=2026 DAY=05 DATA=example

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-05/' :data '.dat'

DROP SCHEMA IF EXISTS day_05 CASCADE;
CREATE SCHEMA day_05;

CREATE TABLE day_05.raw (
    line_no   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line_text text NOT NULL
);

COPY day_05.raw (line_text) FROM :'input_path';

-- One row per button, in input order. Operands stay as text: appends and
-- digit replacements work on the displayed digits, and parts can cast the
-- multiply/divide operands to numeric as needed.
CREATE TABLE day_05.buttons (
    button_no integer PRIMARY KEY,
    label     text NOT NULL,
    kind      text NOT NULL
        CHECK (kind IN ('append', 'multiply', 'divide', 'replace', 'oct', 'bksp')),
    operand_a text,
    operand_b text
);

-- Buttons may share a line or sit on separate lines; WITH ORDINALITY keeps
-- their order within each line.
INSERT INTO day_05.buttons (button_no, label, kind, operand_a, operand_b)
SELECT
    row_number() OVER (ORDER BY raw.line_no, tokens.token_no),
    tokens.match[1],
    CASE
        WHEN tokens.match[1] ~ '^[0-9]+$'         THEN 'append'
        WHEN tokens.match[1] ~ '^\*[0-9]+$'       THEN 'multiply'
        WHEN tokens.match[1] ~ '^/[0-9]+$'        THEN 'divide'
        WHEN tokens.match[1] ~ '^[0-9]+->[0-9]+$' THEN 'replace'
        WHEN tokens.match[1] = 'oct'              THEN 'oct'
        WHEN tokens.match[1] = 'bksp'             THEN 'bksp'
    END,
    substring(tokens.match[1] FROM '^[*/]?([0-9]+)'),
    substring(tokens.match[1] FROM '->([0-9]+)$')
FROM day_05.raw AS raw
CROSS JOIN LATERAL regexp_matches(raw.line_text, '\[([^]]+)\]', 'g')
    WITH ORDINALITY AS tokens(match, token_no);
