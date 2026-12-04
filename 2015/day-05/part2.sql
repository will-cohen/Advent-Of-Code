-- Day 5, Part 2: count strings with a repeated non-overlapping pair and a
-- repeated letter separated by exactly one character.
WITH
-- Enumerate every two-character substring and its 1-based starting position.
pair_occurrences AS (
    SELECT
        raw.line_no,
        pair_start.position,
        substring(raw.string FROM pair_start.position FOR 2) AS pair
    FROM day_05.raw AS raw
    CROSS JOIN LATERAL generate_series(1, char_length(raw.string) - 1)
        AS pair_start(position)
),
-- A later start at least two positions away ensures the matching pairs do not overlap.
repeated_pair_strings AS (
    SELECT DISTINCT first_pair.line_no
    FROM pair_occurrences AS first_pair
    WHERE EXISTS (
        SELECT 1
        FROM pair_occurrences AS later_pair
        WHERE later_pair.line_no = first_pair.line_no
          AND later_pair.pair = first_pair.pair
          AND later_pair.position >= first_pair.position + 2
    )
),
-- Find strings with matching characters exactly two positions apart.
sandwich_strings AS (
    SELECT DISTINCT raw.line_no
    FROM day_05.raw AS raw
    CROSS JOIN LATERAL generate_series(1, char_length(raw.string) - 2)
        AS middle_position(position)
    WHERE substring(raw.string FROM middle_position.position FOR 1)
        = substring(raw.string FROM middle_position.position + 2 FOR 1)
),
-- Both Part 2 rules must hold for a string to be nice.
nice_strings AS (
    SELECT repeated_pair_strings.line_no
    FROM repeated_pair_strings
    JOIN sandwich_strings USING (line_no)
)
SELECT count(*) AS nice_string_count
FROM nice_strings;
