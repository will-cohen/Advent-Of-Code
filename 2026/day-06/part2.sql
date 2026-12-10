-- Day 6, Part 2: orient the grid so lights 1, 2 and 3 sit at their given
-- coordinates, then report where the target light ends up.
--
-- First give every light a (row, col) position in an arbitrary orientation of
-- the grid, using its distances from two corners on the same side. The real
-- orientation is one of the 8 rotations/reflections of that, shifted, so try
-- each one and keep the one that puts all three anchor lights in place.

\if :{?data}
\else
    \set data data-set
\endif

WITH RECURSIVE puzzle(data, light_id, x, y, is_target) AS (
    -- Anchor lights (is_target false) with their required coordinates, and
    -- the light to locate (is_target true, coordinates unknown).
    VALUES
        ('example',  1,    11,   20,   false),
        ('example',  2,    10,   22,   false),
        ('example',  3,    12,   20,   false),
        ('example',  7,    NULL, NULL, true),
        ('data-set', 1,    47,   30,   false),
        ('data-set', 2,    29,   59,   false),
        ('data-set', 3,    56,   35,   false),
        ('data-set', 2026, NULL, NULL, true)
),
anchors AS (
    SELECT light_id, x, y
    FROM puzzle
    WHERE data = :'data' AND NOT is_target
),
target AS (
    SELECT light_id
    FROM puzzle
    WHERE data = :'data' AND is_target
),
corners AS (
    -- Corners are the only lights with exactly two neighbors.
    SELECT light_id AS corner_id
    FROM day_06.degrees
    WHERE degree = 2
),
bfs(corner_id, distance, frontier, visited) AS (
    -- Breadth-first search from every corner, as in part 1: frontier holds
    -- every light exactly `distance` wires from the corner.
    SELECT corner_id, 0, ARRAY[corner_id], ARRAY[corner_id]
    FROM corners

    UNION ALL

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
    SELECT bfs.corner_id, reached.light_id, bfs.distance
    FROM bfs
    CROSS JOIN LATERAL unnest(bfs.frontier) AS reached(light_id)
),
side AS (
    -- Wires along one side of the square grid.
    SELECT sqrt(count(*))::integer - 1 AS length
    FROM day_06.lights
),
reference_corners AS (
    -- The origin corner and a corner one side length away from it, i.e. on
    -- the same side rather than diagonally opposite.
    SELECT
        origin.corner_id AS origin_id,
        min(distances.light_id) AS along_id
    FROM (SELECT min(corner_id) AS corner_id FROM corners) AS origin
    JOIN distances
        ON distances.corner_id = origin.corner_id
    JOIN corners
        ON corners.corner_id = distances.light_id
    CROSS JOIN side
    WHERE distances.distance = side.length
    GROUP BY origin.corner_id
),
positions AS (
    -- With the origin corner at (0, 0) and the other at (0, side), a light at
    -- (row, col) is row + col wires from the origin and row + side - col from
    -- the other corner. Solving those gives its row and column.
    SELECT
        from_origin.light_id,
        (from_origin.distance + from_along.distance - side.length) / 2 AS row_no,
        (from_origin.distance - from_along.distance + side.length) / 2 AS col_no
    FROM reference_corners
    CROSS JOIN side
    JOIN distances AS from_origin
        ON from_origin.corner_id = reference_corners.origin_id
    JOIN distances AS from_along
        ON from_along.corner_id = reference_corners.along_id
        AND from_along.light_id = from_origin.light_id
),
orientations(xr, xc, yr, yc) AS (
    -- The 8 rotations and reflections of a square, as the matrix
    -- [x, y] = [[xr, xc], [yr, yc]] * [row, col].
    VALUES
        ( 1,  0,  0,  1), ( 1,  0,  0, -1), (-1,  0,  0,  1), (-1,  0,  0, -1),
        ( 0,  1,  1,  0), ( 0,  1, -1,  0), ( 0, -1,  1,  0), ( 0, -1, -1,  0)
),
placements AS (
    -- For each orientation, the shift that puts the first anchor in place.
    SELECT
        orientations.*,
        anchors.x - (orientations.xr * positions.row_no + orientations.xc * positions.col_no) AS dx,
        anchors.y - (orientations.yr * positions.row_no + orientations.yc * positions.col_no) AS dy
    FROM orientations
    CROSS JOIN (SELECT * FROM anchors ORDER BY light_id LIMIT 1) AS anchors
    JOIN positions
        ON positions.light_id = anchors.light_id
),
correct_placement AS (
    -- Keep the orientation that also puts every other anchor in place.
    SELECT placements.*
    FROM placements
    WHERE NOT EXISTS (
        SELECT
        FROM anchors
        JOIN positions
            ON positions.light_id = anchors.light_id
        WHERE anchors.x <> placements.dx + placements.xr * positions.row_no + placements.xc * positions.col_no
            OR anchors.y <> placements.dy + placements.yr * positions.row_no + placements.yc * positions.col_no
    )
)
SELECT
    target.light_id,
    format(
        '%s,%s',
        placement.dx + placement.xr * positions.row_no + placement.xc * positions.col_no,
        placement.dy + placement.yr * positions.row_no + placement.yc * positions.col_no
    ) AS coordinates
FROM target
JOIN positions
    ON positions.light_id = target.light_id
CROSS JOIN correct_placement AS placement;
