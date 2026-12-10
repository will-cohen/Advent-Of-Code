-- Day 8: Word Pass
-- Reload the example with: make init YEAR=2026 DAY=08 DATA=example

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-08/' :data '.dat'

DROP SCHEMA IF EXISTS day_08 CASCADE;
CREATE SCHEMA day_08;

-- Three "<label>: <value>" lines: the seed, the password start and length.
CREATE TABLE day_08.raw (
    line_no   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line_text text NOT NULL CHECK (
        line_text ~ '^(Seed: [a-z]+|Password start: [0-9]+|Password length: [0-9]+)$'
    )
);

COPY day_08.raw (line_text) FROM :'input_path';

-- The puzzle parameters as a single row. password_start counts from 1.
CREATE TABLE day_08.params (
    seed            text    NOT NULL CHECK (seed ~ '^[a-z]+$'),
    password_start  bigint  NOT NULL CHECK (password_start >= 1),
    password_length integer NOT NULL CHECK (password_length >= 1)
);

INSERT INTO day_08.params (seed, password_start, password_length)
SELECT
    max(value) FILTER (WHERE label = 'Seed'),
    max(value) FILTER (WHERE label = 'Password start')::bigint,
    max(value) FILTER (WHERE label = 'Password length')::integer
FROM day_08.raw AS raw
CROSS JOIN LATERAL (
    SELECT split_part(raw.line_text, ': ', 1) AS label,
           split_part(raw.line_text, ': ', 2) AS value
) AS parsed;
