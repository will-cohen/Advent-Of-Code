-- Day 1, Part 1: sort both lists, pair values at the same rank, and sum
-- their absolute differences.

-- Assign each left-list ID its position in ascending order.
-- ROW_NUMBER is a window function: it ranks rows without reducing them to
-- one row per distinct ID, so duplicate IDs keep their separate positions.
WITH left_sorted AS (
    SELECT
        row_number() OVER (ORDER BY left_id) AS position,
        left_id
    FROM day_01.location_lists
),
-- Assign each right-list ID its position in ascending order.
right_sorted AS (
    SELECT
        row_number() OVER (ORDER BY right_id) AS position,
        right_id
    FROM day_01.location_lists
),
-- Pair the values with matching positions after sorting.
paired_locations AS (
    SELECT
        left_sorted.left_id,
        right_sorted.right_id
    FROM left_sorted
    JOIN right_sorted USING (position)
)
SELECT SUM(ABS(left_id - right_id)) AS total_distance
FROM paired_locations;
