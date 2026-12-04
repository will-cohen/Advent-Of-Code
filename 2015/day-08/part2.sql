-- Day 8, Part 2: total encoded characters minus the original code characters.
WITH
-- Count source characters and the quotes/backslashes that must be escaped.
literal_lengths AS (
    SELECT
        line_no,
        length(line) AS code_length,
        length(line) - length(replace(line, '"', '')) AS quote_count,
        length(line) - length(replace(line, chr(92), '')) AS backslash_count
    FROM day_08.raw
),
-- The new encoded literal adds outer quotes and escapes every original quote and backslash.
encoded_lengths AS (
    SELECT
        line_no,
        code_length,
        code_length + 2 + quote_count + backslash_count AS encoded_length
    FROM literal_lengths
)
SELECT sum(encoded_length - code_length) AS encoded_minus_code
FROM encoded_lengths;
