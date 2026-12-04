-- Day 14, Part 1: calculate each reindeer's distance after 2503 seconds.
WITH
-- The puzzle race lasts exactly 2503 seconds.
race_duration AS (
    SELECT 2503::bigint AS seconds
),
-- Split the race into complete fly/rest cycles and a partial final cycle.
race_cycles AS (
    SELECT
        reindeer.name,
        reindeer.speed_km_s,
        reindeer.fly_seconds,
        duration.seconds / (reindeer.fly_seconds + reindeer.rest_seconds) AS full_cycles,
        duration.seconds % (reindeer.fly_seconds + reindeer.rest_seconds) AS remaining_seconds
    FROM day_14.reindeer AS reindeer
    -- CROSS JOIN pairs each reindeer with the single shared race duration.
    CROSS JOIN race_duration AS duration
),
-- A reindeer flies during each complete cycle and at most fly_seconds in the remainder.
distances AS (
    SELECT
        name,
        (
            full_cycles * fly_seconds
            + LEAST(remaining_seconds, fly_seconds)
        ) * speed_km_s AS distance_km
    FROM race_cycles
),
-- Keep every reindeer tied for the greatest distance.
leaders AS (
    SELECT name, distance_km
    FROM distances
    WHERE distance_km = (SELECT MAX(distance_km) FROM distances)
)
SELECT name, distance_km
FROM leaders;
