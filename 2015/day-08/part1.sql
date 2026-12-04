-- Day 8, Part 1: total code characters minus in-memory string characters.
WITH
-- Separate the quoted source literal from its unescaped body.
literal_bodies AS (
    SELECT
        line_no,
        length(line) AS code_length,
        substring(line FROM 2 FOR length(line) - 2) AS body
    FROM day_08.raw
),
-- Each supported escape sequence represents one in-memory character.
memory_lengths AS (
    SELECT
        line_no,
        code_length,
        length(regexp_replace(
            body,
            E'\\\\(\\\\|"|x[[:xdigit:]]{2})',
            'X',
            'g'
        )) AS memory_length
    FROM literal_bodies
)
SELECT sum(code_length - memory_length) AS code_minus_memory
FROM memory_lengths;
