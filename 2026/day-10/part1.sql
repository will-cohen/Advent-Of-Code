-- Day 10, Part 1: for each region, find the fewest instructions that put
-- every robot in a shelter of its own, and multiply those together.
--
-- Robots getting in each other's way never costs extra instructions. Robots
-- are interchangeable, so when one robot's route runs into another robot, the
-- first can stop where the second stands and the second carry on along the
-- rest of the route instead, for the same total. Each robot must still cover
-- at least the distance to whichever shelter it ends in, so a region's answer
-- is the cheapest way to give every robot its own shelter, each robot paying
-- its distance to that shelter.
--
-- The open tiles of every region form trees: there are no loops. So a walk
-- that never steps straight back to the tile it came from finds the one route
-- from a robot to each tile it can reach, and stops at dead ends.
WITH RECURSIVE walk(robot_cell, prev_cell, cell_no, steps) AS (
    SELECT cell_no, NULL::integer, cell_no, 0
    FROM day_10.robots

    UNION ALL

    SELECT walk.robot_cell, walk.cell_no, link.next_cell, walk.steps + 1
    FROM walk
    JOIN day_10.links AS link
        ON  link.cell_no = walk.cell_no
        AND link.next_cell IS DISTINCT FROM walk.prev_cell
),
distances AS (
    SELECT robot.region_no, robot.robot_no, shelter.shelter_no, walk.steps
    FROM walk
    JOIN day_10.robots AS robot ON robot.cell_no = walk.robot_cell
    JOIN day_10.shelters AS shelter ON shelter.cell_no = walk.cell_no
),
-- Give the robots their shelters one at a time, in robot_no order. After each
-- robot, keep only the cheapest cost for each set of shelters taken so far.
-- A recursive term may not aggregate its previous round, so each round is one
-- row per region, carrying the sets of shelters taken (as bitmasks) in one
-- array and their costs in another.
placed(region_no, robots_placed, taken, costs) AS (
    SELECT region_no, 0, ARRAY[0], ARRAY[0]
    FROM day_10.regions

    UNION ALL

    SELECT placed.region_no, placed.robots_placed + 1, step.taken, step.costs
    FROM placed
    JOIN day_10.regions AS region ON region.region_no = placed.region_no
    CROSS JOIN LATERAL (
        SELECT
            array_agg(next.taken ORDER BY next.taken) AS taken,
            array_agg(next.cost ORDER BY next.taken) AS costs
        FROM (
            SELECT
                state.taken | (1 << distance.shelter_no) AS taken,
                min(state.cost + distance.steps) AS cost
            FROM unnest(placed.taken, placed.costs) AS state(taken, cost)
            JOIN distances AS distance
                ON  distance.region_no = placed.region_no
                AND distance.robot_no = placed.robots_placed
                AND state.taken & (1 << distance.shelter_no) = 0
            GROUP BY 1
        ) AS next
    ) AS step
    WHERE placed.robots_placed < region.robot_count
)
-- If the robots of some region cannot all reach shelters of their own, that
-- region's cost is NULL. The product aggregate would skip it, so return NULL.
SELECT
    CASE WHEN bool_and(best.cost IS NOT NULL) THEN day_10.product(best.cost) END AS instructions_product
FROM placed
JOIN day_10.regions AS region
    ON  region.region_no = placed.region_no
    AND region.robot_count = placed.robots_placed
CROSS JOIN LATERAL (
    SELECT min(cost) AS cost
    FROM unnest(placed.costs) AS cost
) AS best;
