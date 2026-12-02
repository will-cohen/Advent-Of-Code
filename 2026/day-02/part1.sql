-- Day 2, Part 1: follow the program and sum the distance traveled.
-- The waypoint positions wrap around every six colors. Moving to the
-- current color means one full loop, so that instruction costs six steps.

WITH RECURSIVE robot_walk AS (
    -- Start at the initial red waypoint, before executing any instructions.
    SELECT
        0::bigint AS step,
        0 AS position,
        0::bigint AS total_distance

    UNION ALL

    -- Process the next instruction, wrapping the color difference around
    -- the six-waypoint pattern. A zero difference represents a full loop.
    SELECT
        instructions.step,
        instructions.position,
        robot_walk.total_distance
            + CASE
                WHEN (instructions.position - robot_walk.position + 6) % 6 = 0
                    THEN 6
                ELSE (instructions.position - robot_walk.position + 6) % 6
              END AS total_distance
    FROM robot_walk
    JOIN day_02.instructions AS instructions
        ON instructions.step = robot_walk.step + 1
)
SELECT total_distance AS answer
FROM robot_walk
ORDER BY step DESC
LIMIT 1;
