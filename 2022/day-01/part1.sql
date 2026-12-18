-- Day 1, Part 1: find the largest total carried by any Elf.

-- Assign each input row to an Elf by counting blank separators up to that row.
-- The cumulative window sum advances the group number after every separator.
WITH lines_with_elf AS (
    SELECT
        line_no,
        calories,
        SUM(CASE WHEN calories IS NULL OR calories = '' THEN 1 ELSE 0 END)
            OVER (ORDER BY line_no) AS elf_no
    FROM day_01.raw
),
-- Sum only calorie rows, excluding the blank lines that separate Elves.
elf_calorie_totals AS (
    SELECT
        elf_no,
        SUM(calories::integer) AS total_calories
    FROM lines_with_elf
    WHERE calories IS NOT NULL
      AND calories <> ''
    GROUP BY elf_no
)
SELECT MAX(total_calories) AS most_calories
FROM elf_calorie_totals;
