-- Day 2, Part 2: a report is safe if it already follows the rules or can be
-- made safe by removing one level.

-- Count levels per report so each possible removal position can be tested.
WITH report_sizes AS (
    SELECT report_id, COUNT(*) AS level_count
    FROM day_02.levels
    GROUP BY report_id
),
-- Position zero represents keeping the report unchanged; positions 1..n
-- represent removing that level.
candidate_removals AS (
    SELECT
        report_sizes.report_id,
        removal.position AS removed_position
    FROM report_sizes
    CROSS JOIN LATERAL generate_series(0, report_sizes.level_count) AS removal(position)
),
-- Remove the selected level (if any), then compare each remaining level with
-- its new predecessor.
candidate_adjacent_levels AS (
    SELECT
        candidate_removals.report_id,
        candidate_removals.removed_position,
        day_02.levels.level,
        lag(day_02.levels.level) OVER (
            PARTITION BY candidate_removals.report_id, candidate_removals.removed_position
            ORDER BY day_02.levels.position
        ) AS previous_level
    FROM candidate_removals
    JOIN day_02.levels USING (report_id)
    WHERE candidate_removals.removed_position = 0
       OR day_02.levels.position <> candidate_removals.removed_position
),
-- Apply the same increasing/decreasing tests to every candidate report.
candidate_safety AS (
    SELECT
        report_id,
        removed_position,
        bool_and(level - previous_level BETWEEN 1 AND 3)
            FILTER (WHERE previous_level IS NOT NULL) AS increasing_safe,
        bool_and(previous_level - level BETWEEN 1 AND 3)
            FILTER (WHERE previous_level IS NOT NULL) AS decreasing_safe
    FROM candidate_adjacent_levels
    GROUP BY report_id, removed_position
)
SELECT COUNT(DISTINCT report_id) AS safe_reports
FROM candidate_safety
WHERE increasing_safe OR decreasing_safe;
