-- Day 1, Part 2: multiply each left ID by its count in the left list and
-- its count in the right list, then sum those similarity scores.

-- Count how many times each ID occurs in the left list.
WITH left_frequency AS (
    SELECT left_id AS id, COUNT(*) AS occurrences
    FROM day_01.location_lists
    GROUP BY left_id
),
-- Count how many times each ID occurs in the right list.
right_frequency AS (
    SELECT right_id AS id, COUNT(*) AS occurrences
    FROM day_01.location_lists
    GROUP BY right_id
),
-- IDs absent from the right list contribute nothing, so retain only matches.
similarity_scores AS (
    SELECT
        left_frequency.id
            * left_frequency.occurrences
            * right_frequency.occurrences AS score
    FROM left_frequency
    JOIN right_frequency USING (id)
)
SELECT COALESCE(SUM(score), 0) AS similarity_score
FROM similarity_scores;
