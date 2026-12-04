-- Day 17, Part 2: count target-filling subsets that use the fewest containers.
WITH RECURSIVE
-- Start with the empty subset; each recursive step appends one higher-numbered container.
combinations (last_container_id, volume, container_count) AS (
    SELECT 0, 0, 0

    UNION ALL

    SELECT
        container.container_id,
        combination.volume + container.capacity,
        combination.container_count + 1
    FROM combinations AS combination
    -- CROSS JOIN pairs every partial subset with the single configured target volume.
    CROSS JOIN day_17.target AS target
    JOIN day_17.containers AS container
      ON container.container_id > combination.last_container_id
    WHERE combination.volume + container.capacity <= target.volume
),
-- Restrict candidates to subsets that exactly fill the target volume.
valid_combinations AS (
    SELECT container_count
    FROM combinations
    JOIN day_17.target AS target ON combinations.volume = target.volume
),
-- Identify the smallest container count among all valid subsets.
minimum_container_count AS (
    SELECT min(container_count) AS container_count
    FROM valid_combinations
)
-- Count only subsets using that minimum number of containers.
SELECT count(*) AS minimum_container_combinations
FROM valid_combinations
JOIN minimum_container_count USING (container_count);
