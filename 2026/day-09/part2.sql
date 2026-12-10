-- Day 9, Part 2: repair every damaged trace so that all the traces form one
-- closed loop, and total the print time of the repaired board.
--
-- Work with the connections between neighbouring tiles rather than with tile
-- shapes. Each tile is one byte of a bytea board: the low four bits are the
-- directions it is known to connect to, the high four bits the directions it
-- is known not to (up 1, down 2, left 4, right 8, and the same shifted left
-- by 4). Obstructions, and anything off the board, rule out every direction.
--
-- Each round, a tile first takes in what its neighbours know about the
-- connections they share with it, then keeps only the trace shapes that still
-- fit. Connections that every remaining shape makes are known to be made, and
-- ones that no remaining shape makes are known not to be. This is Part 1's
-- deduction, done one connection at a time.
--
-- When a round learns nothing new, the next round also uses the loop itself.
-- The known connections form chains of traces. A connection between the two
-- ends of one chain would close it into a loop, and as the circuit is a
-- single loop through every trace, that is only allowed for the last chain
-- left, covering every trace. To find each chain's far end, walk along it
-- from every end; the board is a rectangle, so a step up or down is a step of
-- width cells. The search stops once that round learns nothing either.
WITH RECURSIVE rounds(round_no, board, changed) AS (
    SELECT
        0,
        decode(string_agg(lpad(to_hex(
            CASE cell.tile
                WHEN '#' THEN 240
                WHEN '.' THEN 0
                ELSE tile_types.mask | ((15 & ~tile_types.mask) << 4)
            END
        ), 2, '0'), '' ORDER BY cell.cell_no), 'hex'),
        true
    FROM day_09.cells AS cell
    JOIN day_09.tile_types AS tile_types USING (tile)

    UNION ALL

    SELECT rounds.round_no + 1, step.board, step.changed
    FROM rounds
    CROSS JOIN LATERAL (
        WITH RECURSIVE walk(start_cell, prev_cell, cell, steps) AS (
            -- Only after a round that learned nothing: start at every chain
            -- end, a trace with exactly one known connection.
            SELECT cell.cell_no, NULL::integer, cell.cell_no, 0
            FROM day_09.cells AS cell
            WHERE NOT rounds.changed
                AND (get_byte(rounds.board, cell.cell_no - 1) & 15) IN (1, 2, 4, 8)

            UNION ALL

            -- Step along the connection that does not lead back, until the
            -- walk reaches the chain's other end.
            SELECT walk.start_cell, walk.cell, walk.cell + dir.shift, walk.steps + 1
            FROM walk
            CROSS JOIN day_09.dimensions AS dims
            CROSS JOIN LATERAL (
                SELECT get_byte(rounds.board, walk.cell - 1) & 15 AS connected
            ) AS here
            CROSS JOIN LATERAL (
                VALUES (1, -dims.width), (2, dims.width), (4, -1), (8, 1)
            ) AS dir(bit, shift)
            WHERE (walk.steps = 0 OR here.connected NOT IN (1, 2, 4, 8))
                AND (here.connected & dir.bit) <> 0
                AND walk.cell + dir.shift IS DISTINCT FROM walk.prev_cell
        ),
        -- The far end of each chain of at least three traces that does not
        -- yet cover every trace. (In a chain of two, the ends are already
        -- connected.)
        chain_ends AS (
            SELECT walk.start_cell, walk.cell AS end_cell
            FROM walk
            WHERE walk.steps > 1
                AND (get_byte(rounds.board, walk.cell - 1) & 15) IN (1, 2, 4, 8)
                AND walk.steps + 1 < (SELECT count(*) FROM day_09.cells WHERE tile <> '#')
        ),
        known AS (
            SELECT
                cell.cell_no,
                cell.tile,
                own.state AS before,
                own.state
                    | ((nbr.up    & 34)  >> 1)  -- up neighbour's down, as my up
                    | ((nbr.down  & 17)  << 1)  -- down neighbour's up, as my down
                    | ((nbr."left"  & 136) >> 1)  -- left neighbour's right, as my left
                    | ((nbr."right" & 68)  << 1)  -- right neighbour's left, as my right
                    | CASE chain_ends.end_cell
                        WHEN cell.up_cell    THEN 16
                        WHEN cell.down_cell  THEN 32
                        WHEN cell.left_cell  THEN 64
                        WHEN cell.right_cell THEN 128
                        ELSE 0
                    END AS state
            FROM day_09.cells AS cell
            CROSS JOIN LATERAL (
                SELECT get_byte(rounds.board, cell.cell_no - 1) AS state
            ) AS own
            CROSS JOIN LATERAL (
                SELECT
                    coalesce(get_byte(rounds.board, cell.up_cell - 1), 240)    AS up,
                    coalesce(get_byte(rounds.board, cell.down_cell - 1), 240)  AS down,
                    coalesce(get_byte(rounds.board, cell.left_cell - 1), 240)  AS "left",
                    coalesce(get_byte(rounds.board, cell.right_cell - 1), 240) AS "right"
            ) AS nbr
            LEFT JOIN chain_ends ON chain_ends.start_cell = cell.cell_no
        ),
        deduced AS (
            SELECT
                known.cell_no,
                known.before,
                CASE
                    WHEN known.tile = '#' THEN known.before
                    ELSE coalesce(shapes.always | ((15 & ~shapes.ever) << 4), known.state)
                END AS after
            FROM known
            LEFT JOIN LATERAL (
                SELECT bit_and(shape.mask) AS always, bit_or(shape.mask) AS ever
                FROM day_09.tile_types AS shape
                WHERE shape.print_time IS NOT NULL
                    AND (shape.mask & (known.state >> 4)) = 0
                    AND (shape.mask & known.state & 15) = (known.state & 15)
            ) AS shapes ON known.tile <> '#'
        )
        SELECT
            decode(string_agg(lpad(to_hex(deduced.after), 2, '0'), '' ORDER BY deduced.cell_no), 'hex') AS board,
            bool_or(deduced.after <> deduced.before) AS changed
        FROM deduced
    ) AS step
    WHERE rounds.changed OR step.changed
),
final AS (
    SELECT board
    FROM rounds
    ORDER BY round_no DESC
    LIMIT 1
)
-- The position factor is 1, plus 1 per row above, plus 1000 per column to
-- the left. NULL if any trace was left without a shape.
SELECT
    CASE WHEN count(*) = count(tile_types.tile)
        THEN sum(tile_types.print_time * (cell.row_no + 1000 * (cell.col_no - 1)))
    END AS print_time
FROM final
CROSS JOIN day_09.cells AS cell
LEFT JOIN day_09.tile_types AS tile_types
    ON  tile_types.print_time IS NOT NULL
    AND tile_types.mask = (get_byte(final.board, cell.cell_no - 1) & 15)
WHERE cell.tile <> '#';
