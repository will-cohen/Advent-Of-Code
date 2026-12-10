-- Day 9: Peaceful Parlor
-- Reload the example with: make init YEAR=2026 DAY=09 DATA=example

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-09/' :data '.dat'

DROP SCHEMA IF EXISTS day_09 CASCADE;
CREATE SCHEMA day_09;

-- One line per row of the mainboard sketch.
CREATE TABLE day_09.raw (
    line_no   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line_text text NOT NULL CHECK (line_text ~ '^[#.|FJL7-]+$')
);

COPY day_09.raw (line_text) FROM :'input_path';

-- What each kind of tile connects to. An obstruction connects to nothing.
-- A damaged trace is unknown in every direction, so its columns are NULL:
-- that lets a neighbour's tile be read the same way whatever it is. Only
-- traces have a print time.
CREATE TABLE day_09.tile_types (
    tile       text    PRIMARY KEY CHECK (length(tile) = 1),
    up         boolean,
    down       boolean,
    "left"     boolean,
    "right"    boolean,
    print_time integer,
    -- The directions a trace connects to as bits: up 1, down 2, left 4, right 8.
    mask       integer GENERATED ALWAYS AS (
        CASE WHEN up      THEN 1 ELSE 0 END
        + CASE WHEN down    THEN 2 ELSE 0 END
        + CASE WHEN "left"  THEN 4 ELSE 0 END
        + CASE WHEN "right" THEN 8 ELSE 0 END
    ) STORED
);

INSERT INTO day_09.tile_types (tile, up, down, "left", "right", print_time) VALUES
    ('#', false, false, false, false, NULL),
    ('.', NULL,  NULL,  NULL,  NULL,  NULL),
    ('|', true,  true,  false, false, 2),
    ('-', false, false, true,  true,  3),
    ('F', false, true,  false, true,  5),
    ('7', false, true,  true,  false, 7),
    ('L', true,  false, false, true,  11),
    ('J', true,  false, true,  false, 13);

-- One row per tile, numbered in reading order so that cell_no is the tile's
-- position in a string holding the whole board. Each cell also records the
-- cell_no of its four neighbours, or NULL at the edge of the board.
CREATE TABLE day_09.cells (
    cell_no    integer PRIMARY KEY,
    row_no     integer NOT NULL,
    col_no     integer NOT NULL,
    tile       text    NOT NULL REFERENCES day_09.tile_types,
    up_cell    integer REFERENCES day_09.cells,
    down_cell  integer REFERENCES day_09.cells,
    left_cell  integer REFERENCES day_09.cells,
    right_cell integer REFERENCES day_09.cells,
    UNIQUE (row_no, col_no)
);

INSERT INTO day_09.cells (cell_no, row_no, col_no, tile)
SELECT
    row_number() OVER (ORDER BY raw.line_no, chars.col_no),
    raw.line_no,
    chars.col_no,
    chars.tile
FROM day_09.raw AS raw
CROSS JOIN LATERAL regexp_split_to_table(raw.line_text, '') WITH ORDINALITY AS chars(tile, col_no);

-- The board's size. Every row must be the same width, so that the cell below
-- or above another is always width cells away.
CREATE TABLE day_09.dimensions (
    height        integer NOT NULL,
    width         integer NOT NULL,
    shortest_line integer NOT NULL CHECK (shortest_line = width)
);

INSERT INTO day_09.dimensions (height, width, shortest_line)
SELECT count(*), max(length(line_text)), min(length(line_text))
FROM day_09.raw;

UPDATE day_09.cells AS cell
SET up_cell    = (SELECT n.cell_no FROM day_09.cells AS n WHERE n.row_no = cell.row_no - 1 AND n.col_no = cell.col_no),
    down_cell  = (SELECT n.cell_no FROM day_09.cells AS n WHERE n.row_no = cell.row_no + 1 AND n.col_no = cell.col_no),
    left_cell  = (SELECT n.cell_no FROM day_09.cells AS n WHERE n.row_no = cell.row_no AND n.col_no = cell.col_no - 1),
    right_cell = (SELECT n.cell_no FROM day_09.cells AS n WHERE n.row_no = cell.row_no AND n.col_no = cell.col_no + 1);
