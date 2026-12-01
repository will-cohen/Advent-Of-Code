-- Day 1, Part 2: multiply together the three container IDs that appear least
-- often.
WITH id_counts AS (
    -- How many containers carry each ID.
    SELECT
        containers.id,
        COUNT(*) AS occurrences
    FROM day_01.containers AS containers
    GROUP BY containers.id
),
bottom_three AS (
    -- Keep the three least common IDs, preferring higher IDs when counts tie.
    SELECT id
    FROM id_counts
    ORDER BY occurrences ASC, id DESC
    LIMIT 3
)
SELECT day_01.product(id) AS answer
FROM bottom_three
HAVING COUNT(*) = 3; -- No answer unless there are three distinct IDs.
