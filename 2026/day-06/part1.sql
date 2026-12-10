-- Day 6, Part 1: find the light in the exact middle of the grid.
--
-- In a grid, the number of wires between two lights is their Manhattan
-- distance. The middle light of an odd-sized square grid is the only one that
-- is the same distance from all four corners, so search outward from each
-- corner and keep the light whose four distances agree.
WITH RECURSIVE corners AS (
    -- Corners are the only lights with exactly two neighbors.
    SELECT light_id AS corner_id
    FROM day_06.degrees
    WHERE degree = 2
),
bfs(corner_id, distance, frontier, visited) AS (
    -- One row per corner per step: frontier holds every light exactly
    -- `distance` wires from the corner, visited every light seen so far.
    SELECT corner_id, 0, ARRAY[corner_id], ARRAY[corner_id]
    FROM corners

    UNION ALL

    -- The next frontier is every unvisited neighbor of the current one. The
    -- search for a corner stops once no unvisited lights are left.
    SELECT
        bfs.corner_id,
        bfs.distance + 1,
        step.next_frontier,
        bfs.visited || step.next_frontier
    FROM bfs
    CROSS JOIN LATERAL (
        SELECT array_agg(DISTINCT wires.neighbor_id) AS next_frontier
        FROM unnest(bfs.frontier) AS current(light_id)
        JOIN day_06.wires AS wires
            ON wires.light_id = current.light_id
        WHERE wires.neighbor_id <> ALL (bfs.visited)
    ) AS step
    WHERE step.next_frontier IS NOT NULL
),
distances AS (
    -- Distance from each corner to each light.
    SELECT bfs.corner_id, reached.light_id, bfs.distance
    FROM bfs
    CROSS JOIN LATERAL unnest(bfs.frontier) AS reached(light_id)
)
SELECT light_id AS middle_light
FROM distances
GROUP BY light_id
HAVING count(*) = 4
    AND min(distance) = max(distance);
