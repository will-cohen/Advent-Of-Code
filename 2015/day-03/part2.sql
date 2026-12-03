-- Day 3, Part 2: count houses visited by Santa and Robo-Santa together.
WITH RECURSIVE deliveries AS (
    -- Both couriers deliver at the origin before taking any turns.
    SELECT
        raw.line_no,
        0::bigint AS position,
        0::bigint AS santa_x,
        0::bigint AS santa_y,
        0::bigint AS robo_x,
        0::bigint AS robo_y
    FROM day_03.raw AS raw

    UNION ALL

    -- Odd-numbered moves belong to Santa; even-numbered moves belong to Robo-Santa.
    -- Keep both positions so each courier resumes from their own last house.
    SELECT
        deliveries.line_no,
        moves.position,
        CASE WHEN moves.position % 2 = 1
            THEN deliveries.santa_x + moves.dx
            ELSE deliveries.santa_x
        END,
        CASE WHEN moves.position % 2 = 1
            THEN deliveries.santa_y + moves.dy
            ELSE deliveries.santa_y
        END,
        CASE WHEN moves.position % 2 = 0
            THEN deliveries.robo_x + moves.dx
            ELSE deliveries.robo_x
        END,
        CASE WHEN moves.position % 2 = 0
            THEN deliveries.robo_y + moves.dy
            ELSE deliveries.robo_y
        END
    FROM deliveries
    JOIN day_03.moves AS moves
        ON moves.line_no = deliveries.line_no
        AND moves.position = deliveries.position + 1
),
-- Include the shared starting house and the house reached after each move;
-- UNION removes duplicate locations while keeping separate routes distinct.
visited_houses AS (
    SELECT raw.line_no, 0::bigint AS x, 0::bigint AS y
    FROM day_03.raw AS raw

    UNION

    SELECT
        deliveries.line_no,
        CASE WHEN deliveries.position % 2 = 1
            THEN deliveries.santa_x
            ELSE deliveries.robo_x
        END AS x,
        CASE WHEN deliveries.position % 2 = 1
            THEN deliveries.santa_y
            ELSE deliveries.robo_y
        END AS y
    FROM deliveries
    WHERE deliveries.position > 0
)
SELECT COUNT(*) AS houses_visited
FROM visited_houses;
