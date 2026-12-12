-- Day 10, Part 2: every instruction now goes to all of a region's robots at
-- once. For each region, find the fewest instructions that leave every robot
-- in a shelter at the same moment, and multiply those together.
--
-- Search breadth-first through the positions of all of a region's robots
-- together. That is far too many positions to visit them all, so prune the
-- search with a lower bound on the instructions still needed: for every two
-- robots, the exact number of instructions that would get just those two into
-- shelters together. Those pair distances are worked out first, by searching
-- backwards from the shelters.
--
-- Both searches use a recursive UNION, which drops every row equal to one it
-- has already produced, so each position is visited once, at the fewest
-- instructions that reach it. The instruction count must not make rows
-- unequal, so it is kept as the display scale of a numeric zero: 0.000 counts
-- three instructions, yet equals 0 and every other zero. scale() reads it.

DROP TABLE IF EXISTS day_10.robot_cells, day_10.pair_distances;

-- The tiles each robot can reach. Every robot must have an area of its own,
-- so that robots never bump into each other; the primary key checks this.
CREATE TABLE day_10.robot_cells (
    cell_no   integer PRIMARY KEY REFERENCES day_10.cells,
    region_no integer NOT NULL,
    robot_no  integer NOT NULL
);

INSERT INTO day_10.robot_cells (cell_no, region_no, robot_no)
WITH RECURSIVE reach(region_no, robot_no, cell_no) AS (
    SELECT region_no, robot_no, cell_no
    FROM day_10.robots

    UNION

    SELECT reach.region_no, reach.robot_no, link.next_cell
    FROM reach
    JOIN day_10.links AS link ON link.cell_no = reach.cell_no
)
SELECT cell_no, region_no, robot_no
FROM reach;

-- For two robots of a region on tiles cell_a and cell_b (cell_a belonging to
-- the lower-numbered robot), the fewest instructions that put both in
-- shelters together. A robot also pairs with itself, with cell_a = cell_b,
-- which gives its distance on its own; a region of one robot needs that.
--
-- Search backwards from every pair of shelters: the pairs of tiles one
-- instruction takes onto a pair are those whose moves in the same direction
-- end there.
CREATE TABLE day_10.pair_distances AS
WITH RECURSIVE walk(cell_a, cell_b, moves) AS (
    SELECT a.cell_no, b.cell_no, 0::numeric
    FROM day_10.robot_cells AS a
    JOIN day_10.robot_cells AS b
        ON  b.region_no = a.region_no
        AND (b.robot_no > a.robot_no OR b.cell_no = a.cell_no)
    JOIN day_10.cells AS shelter_a ON shelter_a.cell_no = a.cell_no
    JOIN day_10.cells AS shelter_b ON shelter_b.cell_no = b.cell_no
    WHERE shelter_a.tile = 'S'
        AND shelter_b.tile = 'S'

    UNION

    SELECT move_a.cell_no, move_b.cell_no, round(walk.moves, scale(walk.moves) + 1)
    FROM walk
    JOIN day_10.moves AS move_a ON move_a.next_cell = walk.cell_a
    JOIN day_10.moves AS move_b ON move_b.next_cell = walk.cell_b AND move_b.dir = move_a.dir
    -- A robot paired with itself is on one tile, not two.
    WHERE walk.cell_a <> walk.cell_b
        OR move_a.cell_no = move_b.cell_no
)
SELECT cell_a, cell_b, scale(moves) AS moves
FROM walk;

-- Over a million rows: build the key once they are all in, not row by row.
ALTER TABLE day_10.pair_distances ADD PRIMARY KEY (cell_a, cell_b);
ANALYZE day_10.pair_distances;

-- The search. A position is an array of each robot's tile, in robot_no order.
-- Its lower bound is the largest pair distance over every pair of its robots,
-- or NULL if some pair can never be in shelters together. Only the robots'
-- final shelters have a lower bound of 0.
--
-- Searching with a limit, visit only positions where the instructions so far
-- plus the lower bound are within the limit. The bound never drops by more
-- than one per instruction, so every position on a route that stays within
-- the limit is itself within the limit and is still reached by its shortest
-- route. Any limit at least the answer therefore finds the answer. Start the
-- limit at the start's lower bound and raise it by one until a search reaches
-- the shelters; the first limit that does is the answer. Raise it one at a
-- time, because each instruction of slack roughly doubles the positions the
-- search visits. Give up after 100 tries.
WITH RECURSIVE starts AS (
    SELECT
        robot.region_no,
        array_agg(robot.cell_no ORDER BY robot.robot_no) AS cells
    FROM day_10.robots AS robot
    GROUP BY robot.region_no
),
start_bounds AS (
    SELECT
        a.region_no,
        CASE WHEN bool_and(pair.moves IS NOT NULL) THEN max(pair.moves) END AS lower_bound
    FROM day_10.robots AS a
    JOIN day_10.robots AS b
        ON  b.region_no = a.region_no
        AND b.robot_no >= a.robot_no
    LEFT JOIN day_10.pair_distances AS pair
        ON  pair.cell_a = a.cell_no
        AND pair.cell_b = b.cell_no
    GROUP BY a.region_no
),
attempts(region_no, attempt, moves) AS (
    SELECT region_no, 0, NULL::integer
    FROM starts

    UNION ALL

    SELECT attempts.region_no, attempts.attempt + 1, result.moves
    FROM attempts
    JOIN starts USING (region_no)
    JOIN start_bounds USING (region_no)
    CROSS JOIN LATERAL (
        SELECT start_bounds.lower_bound + attempts.attempt AS max_moves
    ) AS limits
    CROSS JOIN LATERAL (
        WITH RECURSIVE search(cells, moves, lower_bound) AS (
            SELECT starts.cells, 0::numeric, start_bounds.lower_bound

            UNION

            SELECT next.cells, round(search.moves, scale(search.moves) + 1), bound.lower_bound
            FROM search
            CROSS JOIN LATERAL (
                SELECT move.dir, array_agg(move.next_cell ORDER BY robot.robot_no) AS cells
                FROM unnest(search.cells) WITH ORDINALITY AS robot(cell_no, robot_no)
                JOIN day_10.moves AS move ON move.cell_no = robot.cell_no
                GROUP BY move.dir
            ) AS next
            CROSS JOIN LATERAL (
                SELECT CASE WHEN bool_and(pair.moves IS NOT NULL) THEN max(pair.moves) END AS lower_bound
                FROM unnest(next.cells) WITH ORDINALITY AS a(cell_no, robot_no)
                JOIN unnest(next.cells) WITH ORDINALITY AS b(cell_no, robot_no)
                    ON b.robot_no >= a.robot_no
                LEFT JOIN day_10.pair_distances AS pair
                    ON  pair.cell_a = a.cell_no
                    AND pair.cell_b = b.cell_no
            ) AS bound
            WHERE scale(search.moves) + 1 + bound.lower_bound <= limits.max_moves
        )
        SELECT min(scale(moves)) AS moves
        FROM search
        WHERE lower_bound = 0
    ) AS result
    WHERE attempts.moves IS NULL
        AND attempts.attempt < 100
)
-- A region with no answer makes the product NULL.
SELECT
    CASE WHEN bool_and(solved.moves IS NOT NULL) THEN day_10.product(solved.moves) END AS instructions_product
FROM day_10.regions AS region
LEFT JOIN attempts AS solved
    ON  solved.region_no = region.region_no
    AND solved.moves IS NOT NULL;
