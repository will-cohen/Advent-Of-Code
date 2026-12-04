-- Day 17, Part 1: count distinct container subsets that sum to the target volume.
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
-- Keep every subset whose filled containers exactly reach the target.
valid_combinations AS (
    SELECT container_count
    FROM combinations
    JOIN day_17.target AS target ON combinations.volume = target.volume
)
-- Each path represents one subset, and duplicate capacities remain distinct containers.
SELECT count(*) AS container_combinations
FROM valid_combinations;
