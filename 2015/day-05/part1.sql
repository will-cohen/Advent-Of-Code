-- Day 5, Part 1: count strings with at least three vowels, a doubled letter,
-- and none of the forbidden substrings.
WITH
-- Measure each independent rule for every input string.
string_rules AS (
    SELECT
        line_no,
        length(regexp_replace(string, '[^aeiou]', '', 'g')) >= 3 AS has_three_vowels,
        string ~ '([a-z])\1' AS has_double_letter,
        string ~ '(ab|cd|pq|xy)' AS has_forbidden_substring
    FROM day_05.raw
),
-- Keep strings that satisfy both positive rules and avoid the forbidden rule.
nice_strings AS (
    SELECT line_no
    FROM string_rules
    WHERE has_three_vowels
      AND has_double_letter
      AND NOT has_forbidden_substring
)
SELECT count(*) AS nice_string_count
FROM nice_strings;
