-- Day 9, Part 1: deduce as many damaged traces as possible and total the
-- print time of every known trace.
--
-- Every trace connects in exactly two directions, and two neighbouring tiles
-- either both connect towards each other or neither does. So for each side of
-- a damaged trace, its neighbour says whether a connection is required (a
-- trace pointing at it), ruled out (the board's edge, an obstruction, or a
-- trace pointing elsewhere) or still unknown (another damaged trace). When
-- only one of the six trace shapes fits what is known, that is its shape.
--
-- Deduce in rounds: each round fills in every damaged trace that has only one
-- possible shape, and the search stops when a round fills in nothing. A
-- recursive CTE may read its previous round only once, so each round carries
-- the whole board as a single bytea, one byte per tile in cell_no order.
-- bytea rather than text, because get_byte reads a byte directly, whereas
-- substr on a UTF-8 string has to walk every character before the one wanted.
WITH RECURSIVE rounds(round_no, board) AS (
    SELECT 0, convert_to(string_agg(tile, '' ORDER BY cell_no), 'UTF8')
    FROM day_09.cells

    UNION ALL

    SELECT rounds.round_no + 1, step.board
    FROM rounds
    CROSS JOIN LATERAL (
        SELECT
            convert_to(string_agg(coalesce(deduced.tile, current.tile), '' ORDER BY cell.cell_no), 'UTF8') AS board,
            count(deduced.tile) AS deduced_count
        FROM day_09.cells AS cell
        CROSS JOIN LATERAL (
            SELECT chr(get_byte(rounds.board, cell.cell_no - 1)) AS tile
        ) AS current
        LEFT JOIN LATERAL (
            SELECT min(shape.tile) AS tile
            -- Off the edge of the board reads as an obstruction.
            FROM day_09.tile_types AS up
            JOIN day_09.tile_types AS down    ON down.tile    = coalesce(chr(get_byte(rounds.board, cell.down_cell - 1)), '#')
            JOIN day_09.tile_types AS "left"  ON "left".tile  = coalesce(chr(get_byte(rounds.board, cell.left_cell - 1)), '#')
            JOIN day_09.tile_types AS "right" ON "right".tile = coalesce(chr(get_byte(rounds.board, cell.right_cell - 1)), '#')
            JOIN day_09.tile_types AS shape
                ON  shape.print_time IS NOT NULL
                AND (up.down        IS NULL OR up.down        = shape.up)
                AND (down.up        IS NULL OR down.up        = shape.down)
                AND ("left"."right" IS NULL OR "left"."right" = shape."left")
                AND ("right"."left" IS NULL OR "right"."left" = shape."right")
            WHERE current.tile = '.'
                AND up.tile = coalesce(chr(get_byte(rounds.board, cell.up_cell - 1)), '#')
            HAVING count(*) = 1
        ) AS deduced ON true
    ) AS step
    WHERE step.deduced_count > 0
),
final AS (
    SELECT board
    FROM rounds
    ORDER BY round_no DESC
    LIMIT 1
)
-- The position factor is 1, plus 1 per row above, plus 1000 per column to the left.
SELECT sum(tile_types.print_time * (cell.row_no + 1000 * (cell.col_no - 1))) AS print_time
FROM final
CROSS JOIN day_09.cells AS cell
JOIN day_09.tile_types AS tile_types ON tile_types.tile = chr(get_byte(final.board, cell.cell_no - 1))
WHERE tile_types.print_time IS NOT NULL;
