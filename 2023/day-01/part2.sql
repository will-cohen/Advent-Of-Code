-- Day 1, Part 2: include digit words, including overlapping words, then sum
-- each line's first and last recognized digit.

-- Enumerate every character offset so a word can start even when it overlaps
-- a previously recognized digit word (for example, "twone").
WITH character_positions AS (
    SELECT
        raw.line_no,
        raw.calibration,
        positions.position
    FROM day_01.raw AS raw
    CROSS JOIN LATERAL generate_series(1, char_length(raw.calibration))
        AS positions(position)
),
-- Match a digit or digit word anchored at each offset. Checking every offset
-- preserves overlaps instead of consuming a matched word.
matched_tokens AS (
    SELECT
        line_no,
        position,
        (regexp_match(
            substring(calibration FROM position),
            '^(one|two|three|four|five|six|seven|eight|nine|[0-9])'
        ))[1] AS token
    FROM character_positions
),
-- Convert each recognized token to its numeric value and discard non-matches.
recognized_digits AS (
    SELECT
        line_no,
        position,
        CASE token
            WHEN 'one' THEN 1
            WHEN 'two' THEN 2
            WHEN 'three' THEN 3
            WHEN 'four' THEN 4
            WHEN 'five' THEN 5
            WHEN 'six' THEN 6
            WHEN 'seven' THEN 7
            WHEN 'eight' THEN 8
            WHEN 'nine' THEN 9
            ELSE token::integer
        END AS digit
    FROM matched_tokens
    WHERE token IS NOT NULL
),
-- Keep the recognized digits in input order so the first and last can be
-- combined into the line's two-digit calibration value.
calibration_digits AS (
    SELECT
        line_no,
        array_agg(digit ORDER BY position) AS digits
    FROM recognized_digits
    GROUP BY line_no
)
SELECT SUM(digits[1] * 10 + digits[array_length(digits, 1)]) AS calibration_sum
FROM calibration_digits;
