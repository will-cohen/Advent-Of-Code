-- Day 2, Part 1: a report is safe when all adjacent changes are 1-3 levels
-- in the same direction.

-- Compare each level with the preceding level in its report.
WITH adjacent_levels AS (
    SELECT
        report_id,
        level,
        lag(level) OVER (PARTITION BY report_id ORDER BY position) AS previous_level
    FROM day_02.levels
),
-- A report is safe if every adjacent pair satisfies the increasing rule or
-- every adjacent pair satisfies the decreasing rule.
report_safety AS (
    SELECT
        report_id,
        bool_and(level - previous_level BETWEEN 1 AND 3)
            FILTER (WHERE previous_level IS NOT NULL) AS increasing_safe,
        bool_and(previous_level - level BETWEEN 1 AND 3)
            FILTER (WHERE previous_level IS NOT NULL) AS decreasing_safe
    FROM adjacent_levels
    GROUP BY report_id
)
SELECT COUNT(*) AS safe_reports
FROM report_safety
WHERE increasing_safe OR decreasing_safe;
