-- Day 12: Unfathomable Workshop
-- Reload the example with: make init YEAR=2026 DAY=12 DATA=example

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-12/' :data '.dat'

DROP SCHEMA IF EXISTS day_12 CASCADE;
CREATE SCHEMA day_12;

-- The schematic, one line per row. Blank lines separate the diagrams.
CREATE TABLE day_12.raw (
    line_no   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line_text text NOT NULL
);

COPY day_12.raw (line_text) FROM :'input_path';

-- Each room type starts with a 'Room "X":' header, then a blank line, its
-- recursive diagram, another blank line and its mundane diagram. Both
-- diagrams are room_size by room_size squares; room_size is read from the
-- width of the first diagram line. The doors sit in the middle of each wall
-- (checked below), so room_size must be odd.
CREATE TABLE day_12.rooms (
    room_name   text    PRIMARY KEY CHECK (length(room_name) = 1),
    header_line integer NOT NULL UNIQUE,
    room_size   integer NOT NULL CHECK (room_size % 2 = 1)
);

INSERT INTO day_12.rooms (room_name, header_line, room_size)
SELECT
    substring(header.line_text FROM '^Room "(.)":$'),
    header.line_no,
    length(first_row.line_text)
FROM day_12.raw AS header
JOIN day_12.raw AS first_row ON first_row.line_no = header.line_no + 2
WHERE header.line_text LIKE 'Room %';

-- The recursive diagram: which room type to deploy in each position.
CREATE TABLE day_12.layout (
    room_name  text    NOT NULL REFERENCES day_12.rooms,
    row_no     integer NOT NULL,
    col_no     integer NOT NULL,
    child_name text    NOT NULL REFERENCES day_12.rooms,
    PRIMARY KEY (room_name, row_no, col_no)
);

INSERT INTO day_12.layout (room_name, row_no, col_no, child_name)
SELECT room.room_name, r.row_no, c.col_no, substr(line.line_text, c.col_no + 1, 1)
FROM day_12.rooms AS room
CROSS JOIN generate_series(0, room.room_size - 1) AS r(row_no)
JOIN day_12.raw AS line ON line.line_no = room.header_line + 2 + r.row_no
CROSS JOIN generate_series(0, room.room_size - 1) AS c(col_no);

-- The mundane diagram: '#' for a wall, '.' for empty space.
CREATE TABLE day_12.floor (
    room_name text    NOT NULL REFERENCES day_12.rooms,
    row_no    integer NOT NULL,
    col_no    integer NOT NULL,
    tile      text    NOT NULL CHECK (tile IN ('#', '.')),
    PRIMARY KEY (room_name, row_no, col_no)
);

INSERT INTO day_12.floor (room_name, row_no, col_no, tile)
SELECT room.room_name, r.row_no, c.col_no, substr(line.line_text, c.col_no + 1, 1)
FROM day_12.rooms AS room
CROSS JOIN generate_series(0, room.room_size - 1) AS r(row_no)
JOIN day_12.raw AS line ON line.line_no = room.header_line + 3 + room.room_size + r.row_no
CROSS JOIN generate_series(0, room.room_size - 1) AS c(col_no);

-- The four walls of a room, named by the direction you face to walk through
-- them, with the step that direction takes.
CREATE TABLE day_12.sides (
    side     text    PRIMARY KEY,
    opposite text    NOT NULL UNIQUE REFERENCES day_12.sides DEFERRABLE INITIALLY DEFERRED,
    d_row    integer NOT NULL,
    d_col    integer NOT NULL
);

INSERT INTO day_12.sides (side, opposite, d_row, d_col) VALUES
    ('U', 'D', -1,  0),
    ('D', 'U',  1,  0),
    ('L', 'R',  0, -1),
    ('R', 'L',  0,  1);

-- The one opening in each wall of a mundane room. The primary key checks
-- there is only one per wall. They must all be in the middle, so that the
-- doors of any two neighbouring rooms line up.
CREATE TABLE day_12.doors (
    room_name text    NOT NULL REFERENCES day_12.rooms,
    side      text    NOT NULL REFERENCES day_12.sides,
    row_no    integer NOT NULL,
    col_no    integer NOT NULL,
    room_size integer NOT NULL,
    PRIMARY KEY (room_name, side),
    CHECK (CASE WHEN side IN ('L', 'R') THEN row_no ELSE col_no END * 2 + 1 = room_size)
);

INSERT INTO day_12.doors (room_name, side, row_no, col_no, room_size)
SELECT tile.room_name, wall.side, tile.row_no, tile.col_no, room.room_size
FROM day_12.floor AS tile
JOIN day_12.rooms AS room USING (room_name)
CROSS JOIN LATERAL (
    SELECT CASE
        WHEN tile.col_no = 0 THEN 'L'
        WHEN tile.col_no = room.room_size - 1 THEN 'R'
        WHEN tile.row_no = 0 THEN 'U'
        WHEN tile.row_no = room.room_size - 1 THEN 'D'
    END
) AS wall(side)
WHERE tile.tile = '.'
    AND wall.side IS NOT NULL;

-- How the rooms are summarized.
--
-- Every crossing between two rooms, at any scale, is a pair of facing doors
-- of two neighbouring mundane rooms. So a room of any size, mundane or
-- expanded, only matters to the rest of the map through the doors on its
-- outer walls ("ports") and the fewest steps between them inside it. A port
-- is named by its wall and its pos: how many mundane rooms along that wall
-- it is (0 for a mundane room's own door).
--
-- A port that leads to no other port of its room is a dead end: a path
-- through it can only come straight back out. Leaving those out keeps the
-- summaries tiny: no room of the input or the example keeps more than four
-- ports, however large it grows.
CREATE TYPE day_12.arc AS (
    room_name text,
    from_node text,
    to_node   text,
    steps     bigint
);

CREATE TYPE day_12.port AS (
    room_name text,
    node      text,
    side      text,
    pos       bigint
);

-- The fewest steps from port (from_side, from_pos) of room room_name to
-- port (to_side, to_pos), staying inside the room.
CREATE TYPE day_12.link AS (
    room_name text,
    from_side text,
    from_pos  bigint,
    to_side   text,
    to_pos    bigint,
    steps     bigint
);

-- Given each room type's graph (arcs between named nodes) and which of its
-- nodes are ports, find the fewest steps between every two ports of a room.
--
-- Bellman-Ford from every port at once: each row of the search holds one
-- port's best distances so far, as a jsonb object from node to steps, and
-- the frontier of nodes whose distance improved last round. A round relaxes
-- only the arcs leaving the frontier. When nothing improves the frontier is
-- NULL, and that last row holds the final distances.
CREATE FUNCTION day_12.summarize(arcs day_12.arc[], ports day_12.port[])
RETURNS day_12.link[]
LANGUAGE sql IMMUTABLE
AS $$
    WITH RECURSIVE
    -- room_name -> { from_node: { to_node: steps } }
    adjacency AS (
        SELECT room_name, jsonb_object_agg(from_node, next_nodes) AS next_nodes
        FROM (
            SELECT room_name, from_node, jsonb_object_agg(to_node, steps) AS next_nodes
            FROM (
                SELECT room_name, from_node, to_node, min(steps) AS steps
                FROM unnest(arcs)
                GROUP BY room_name, from_node, to_node
            ) AS arc
            GROUP BY room_name, from_node
        ) AS node
        GROUP BY room_name
    ),
    search(room_name, source, reached, frontier) AS (
        SELECT room_name, node, jsonb_build_object(node, 0), ARRAY[node]
        FROM unnest(ports)

        UNION ALL

        SELECT s.room_name, s.source, s.reached || step.improved, step.frontier
        FROM search AS s
        JOIN adjacency AS adj ON adj.room_name = s.room_name
        CROSS JOIN LATERAL (
            SELECT coalesce(jsonb_object_agg(node, steps), '{}'), array_agg(node)
            FROM (
                SELECT next.key AS node,
                       min((s.reached ->> here.node)::bigint + next.value::bigint) AS steps
                FROM unnest(s.frontier) AS here(node)
                CROSS JOIN LATERAL jsonb_each_text(adj.next_nodes -> here.node) AS next
                GROUP BY next.key
            ) AS candidate
            WHERE coalesce(candidate.steps < (s.reached ->> candidate.node)::bigint, true)
        ) AS step(improved, frontier)
        WHERE s.frontier IS NOT NULL
    )
    SELECT coalesce(array_agg(ROW(
        src.room_name, src.side, src.pos, dst.side, dst.pos,
        (s.reached ->> dst.node)::bigint
    )::day_12.link), '{}')
    FROM search AS s
    JOIN unnest(ports) AS src ON src.room_name = s.room_name AND src.node = s.source
    JOIN unnest(ports) AS dst
        ON  dst.room_name = s.room_name
        AND dst.node <> s.source
        AND s.reached ? dst.node
    WHERE s.frontier IS NULL
$$;

-- The summary of every room type deployed in mundane mode: a graph of its
-- empty spaces, one step between neighbours, whose ports are its doors.
CREATE FUNCTION day_12.mundane_links() RETURNS day_12.link[]
LANGUAGE sql STABLE
AS $$
    SELECT day_12.summarize(
        ARRAY(
            SELECT ROW(
                here.room_name,
                format('%s,%s', here.row_no, here.col_no),
                format('%s,%s', there.row_no, there.col_no),
                1
            )::day_12.arc
            FROM day_12.floor AS here
            CROSS JOIN day_12.sides AS dir
            JOIN day_12.floor AS there
                ON  there.room_name = here.room_name
                AND there.row_no = here.row_no + dir.d_row
                AND there.col_no = here.col_no + dir.d_col
            WHERE here.tile = '.'
                AND there.tile = '.'
        ),
        ARRAY(
            SELECT ROW(room_name, format('%s,%s', row_no, col_no), side, 0)::day_12.port
            FROM day_12.doors
        )
    )
$$;

-- The summary of every room type deployed in recursive mode, given the
-- summaries of the rooms it is filled with (children) and how many mundane
-- rooms wide each of those is (child_span).
--
-- The nodes of a room's graph are the ports of the children in its layout.
-- A child's links are arcs between its own ports, and two facing ports of
-- neighbouring children are one step apart. The room's own ports are the
-- children's ports on its outer walls.
CREATE FUNCTION day_12.expand(children day_12.link[], child_span bigint)
RETURNS day_12.link[]
LANGUAGE sql STABLE
AS $$
    WITH
    child_link AS (
        SELECT lay.room_name, lay.row_no, lay.col_no,
               link.from_side, link.from_pos, link.to_side, link.to_pos, link.steps
        FROM day_12.layout AS lay
        JOIN unnest(children) AS link ON link.room_name = lay.child_name
    ),
    -- Each child port, and the name the facing port of the neighbouring
    -- child would have.
    node AS (
        SELECT
            port.*,
            format('%s,%s,%s,%s', port.row_no, port.col_no, port.side, port.pos) AS node,
            format('%s,%s,%s,%s', port.row_no + dir.d_row, port.col_no + dir.d_col,
                   dir.opposite, port.pos) AS facing
        FROM (
            SELECT DISTINCT room_name, row_no, col_no, from_side AS side, from_pos AS pos
            FROM child_link
        ) AS port
        JOIN day_12.sides AS dir USING (side)
    ),
    arc AS (
        SELECT room_name,
               format('%s,%s,%s,%s', row_no, col_no, from_side, from_pos),
               format('%s,%s,%s,%s', row_no, col_no, to_side, to_pos),
               steps
        FROM child_link

        UNION ALL

        SELECT here.room_name, here.node, there.node, 1
        FROM node AS here
        JOIN node AS there ON there.room_name = here.room_name AND there.node = here.facing
    ),
    port AS (
        SELECT here.room_name, here.node, here.side,
               CASE WHEN here.side IN ('L', 'R') THEN here.row_no ELSE here.col_no END
                   * child_span + here.pos AS pos
        FROM node AS here
        JOIN day_12.rooms AS room USING (room_name)
        WHERE (here.side = 'L' AND here.col_no = 0)
            OR (here.side = 'R' AND here.col_no = room.room_size - 1)
            OR (here.side = 'U' AND here.row_no = 0)
            OR (here.side = 'D' AND here.row_no = room.room_size - 1)
    )
    SELECT day_12.summarize(
        ARRAY(SELECT arc::day_12.arc FROM arc),
        ARRAY(SELECT port::day_12.port FROM port)
    )
$$;
