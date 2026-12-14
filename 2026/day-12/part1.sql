-- Day 12, Part 1: deploy room T recursively, expand it eight more times,
-- deploy everything in mundane mode, and find the fewest steps from the
-- leftmost column to the rightmost.
--
-- Build the summaries level by level: room T deployed recursively with no
-- expansions is the layout filled with mundane rooms, and each expansion
-- fills the layout with the previous level's rooms instead. The whole map is
-- room T at the last level, so the answer is its shortest link from a port on
-- its left wall to one on its right wall.
WITH RECURSIVE level(expansions, span, links) AS (
    SELECT 0, room.room_size::bigint, day_12.expand(day_12.mundane_links(), 1)
    FROM day_12.rooms AS room
    WHERE room.room_name = 'T'

    UNION ALL

    SELECT expansions + 1, span * room.room_size, day_12.expand(links, span)
    FROM level
    JOIN day_12.rooms AS room ON room.room_name = 'T'
    WHERE expansions < 8
)
SELECT min(link.steps) AS fewest_steps
FROM level
CROSS JOIN LATERAL unnest(level.links) AS link
WHERE level.expansions = 8
    AND link.room_name = 'T'
    AND link.from_side = 'L'
    AND link.to_side = 'R';
