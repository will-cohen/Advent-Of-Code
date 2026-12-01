-- Day 1, Part 1: multiply together the three container IDs that appear most
-- often.
WITH id_counts AS (
    -- How many containers carry each ID.
    SELECT
        containers.id,
        COUNT(*) AS occurrences
    FROM day_01.containers AS containers
    GROUP BY containers.id
),
ranked_ids AS (
    -- Rank IDs from most to least common. ROW_NUMBER is a window function: it
    -- numbers rows 1, 2, 3, ... in the OVER (ORDER BY ...) order. The id
    -- tiebreaker keeps the ranking deterministic if counts are equal.
    SELECT
        id_counts.id,
        ROW_NUMBER() OVER (
            ORDER BY id_counts.occurrences DESC, id_counts.id DESC
        ) AS popularity_rank
    FROM id_counts AS id_counts
),
top_three AS (
    -- Keep only the three most common IDs.
    SELECT ranked_ids.id
    FROM ranked_ids AS ranked_ids
    WHERE ranked_ids.popularity_rank <= 3
)
-- PostgreSQL has no built-in product aggregate, so multiply the three rows
-- together with a CROSS JOIN: each table contributes one row per ID, and the
-- rank filters pick a different ID from each copy.
SELECT first_id.id * second_id.id * third_id.id AS answer
FROM ranked_ids AS first_id
CROSS JOIN ranked_ids AS second_id
CROSS JOIN ranked_ids AS third_id
WHERE first_id.popularity_rank = 1
  AND second_id.popularity_rank = 2
  AND third_id.popularity_rank = 3;
