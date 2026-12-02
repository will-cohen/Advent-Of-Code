-- Day 2, Part 2: always use the remaining color that travels furthest.
-- Count each color once, then consume one instruction at a time in greedy
-- order. The robot's position changes after every instruction.

WITH RECURSIVE
-- Count the available instructions for each waypoint color.
color_counts AS (
    SELECT
        COUNT(*) FILTER (WHERE position = 0) AS red_left,
        COUNT(*) FILTER (WHERE position = 1) AS orange_left,
        COUNT(*) FILTER (WHERE position = 2) AS yellow_left,
        COUNT(*) FILTER (WHERE position = 3) AS green_left,
        COUNT(*) FILTER (WHERE position = 4) AS blue_left,
        COUNT(*) FILTER (WHERE position = 5) AS violet_left
    FROM day_02.instructions
),
-- Choose the furthest available color on each turn and track the running total.
robot_walk (
    step,
    position,
    red_left,
    orange_left,
    yellow_left,
    green_left,
    blue_left,
    violet_left,
    total_distance
) AS (
    -- Begin at the initial red waypoint with all program instructions unused.
    SELECT
        0::bigint,
        0,
        color_counts.red_left,
        color_counts.orange_left,
        color_counts.yellow_left,
        color_counts.green_left,
        color_counts.blue_left,
        color_counts.violet_left,
        0::bigint
    FROM color_counts

    UNION ALL

    -- Select the remaining instruction with the greatest distance, then
    -- decrement that color's count and continue from its waypoint.
    SELECT
        robot_walk.step + 1,
        next_instruction.position,
        robot_walk.red_left
            - CASE WHEN next_instruction.position = 0 THEN 1 ELSE 0 END,
        robot_walk.orange_left
            - CASE WHEN next_instruction.position = 1 THEN 1 ELSE 0 END,
        robot_walk.yellow_left
            - CASE WHEN next_instruction.position = 2 THEN 1 ELSE 0 END,
        robot_walk.green_left
            - CASE WHEN next_instruction.position = 3 THEN 1 ELSE 0 END,
        robot_walk.blue_left
            - CASE WHEN next_instruction.position = 4 THEN 1 ELSE 0 END,
        robot_walk.violet_left
            - CASE WHEN next_instruction.position = 5 THEN 1 ELSE 0 END,
        robot_walk.total_distance + next_instruction.distance
    FROM robot_walk
    -- The lateral lookup evaluates the six colors against this turn's
    -- position and remaining counts, then keeps the one with greatest travel.
    CROSS JOIN LATERAL (
        SELECT
            candidates.position,
            CASE
                WHEN (candidates.position - robot_walk.position + 6) % 6 = 0
                    THEN 6
                ELSE (candidates.position - robot_walk.position + 6) % 6
            END AS distance
        FROM (
            VALUES
                (0, robot_walk.red_left),
                (1, robot_walk.orange_left),
                (2, robot_walk.yellow_left),
                (3, robot_walk.green_left),
                (4, robot_walk.blue_left),
                (5, robot_walk.violet_left)
        ) AS candidates (position, remaining)
        WHERE candidates.remaining > 0
        ORDER BY distance DESC
        LIMIT 1
    ) AS next_instruction
)
SELECT total_distance AS answer
FROM robot_walk
ORDER BY step DESC
LIMIT 1;
