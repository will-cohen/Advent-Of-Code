-- Day 3, Part 1: count the distinct houses Santa visits.
WITH RECURSIVE visits AS (
    -- Santa delivers to the starting house before following any directions.
    SELECT
        raw.line_no,
        0::bigint AS position,
        0::bigint AS x,
        0::bigint AS y
    FROM day_03.raw AS raw

    UNION ALL

    -- Follow the next move from each route, updating the current coordinates.
    SELECT
        visits.line_no,
        moves.position,
        visits.x + moves.dx,
        visits.y + moves.dy
    FROM visits
    JOIN day_03.moves AS moves
        ON moves.line_no = visits.line_no
        AND moves.position = visits.position + 1
),
-- Remove repeated visits while keeping separate input lines as separate routes.
visited_houses AS (
    SELECT DISTINCT line_no, x, y
    FROM visits
)
-- The origin is included in visits, so it is counted even when no moves occur.
SELECT COUNT(*) AS houses_visited
FROM visited_houses;
