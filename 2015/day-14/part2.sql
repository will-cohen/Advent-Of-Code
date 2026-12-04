-- Day 14, Part 2: award each reindeer in the lead one point at every second.
WITH
-- The puzzle race lasts exactly 2503 seconds.
race_duration AS (
    SELECT 2503::bigint AS seconds
),
-- Generate the instant at the end of every second of the race.
race_seconds AS (
    SELECT generate_series(1, duration.seconds) AS second
    FROM race_duration AS duration
),
-- Calculate each reindeer's distance at the end of every second.
second_distances AS (
    SELECT
        reindeer.name,
        race_seconds.second,
        (
            (
                race_seconds.second
                / (reindeer.fly_seconds + reindeer.rest_seconds)
            ) * reindeer.fly_seconds
            + LEAST(
                race_seconds.second
                    % (reindeer.fly_seconds + reindeer.rest_seconds),
                reindeer.fly_seconds
            )
        ) * reindeer.speed_km_s AS distance_km
    FROM day_14.reindeer AS reindeer
    -- CROSS JOIN pairs every reindeer with each instant in the race.
    CROSS JOIN race_seconds
),
-- Rank reindeer independently at each second; RANK preserves ties for the lead.
ranked_distances AS (
    SELECT
        name,
        second,
        RANK() OVER (PARTITION BY second ORDER BY distance_km DESC) AS lead_rank
    FROM second_distances
),
-- Each reindeer earns one point for each second where it shares the lead.
scores AS (
    SELECT
        name,
        COUNT(*) FILTER (WHERE lead_rank = 1) AS points
    FROM ranked_distances
    GROUP BY name
),
-- Return every reindeer tied for the highest total score.
winners AS (
    SELECT name, points
    FROM scores
    WHERE points = (SELECT MAX(points) FROM scores)
)
SELECT name, points
FROM winners;
