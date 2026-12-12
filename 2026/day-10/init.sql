-- Day 10: Icy Expanse
-- Reload the example with: make init YEAR=2026 DAY=10 DATA=example

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-10/' :data '.dat'

DROP SCHEMA IF EXISTS day_10 CASCADE;
CREATE SCHEMA day_10;

-- One line per row of the map. Blank lines separate the regions.
CREATE TABLE day_10.raw (
    line_no   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line_text text NOT NULL CHECK (line_text ~ '^[#.@S]*$')
);

COPY day_10.raw (line_text) FROM :'input_path';

-- One row per tile a robot can stand on: crystals are left out. A region's
-- number is 1 plus the blank lines above it. Tiles keep the line number of
-- the file as their row, so tiles in different regions are never neighbours.
CREATE TABLE day_10.cells (
    cell_no   integer PRIMARY KEY,
    region_no integer NOT NULL,
    row_no    integer NOT NULL,
    col_no    integer NOT NULL,
    tile      text    NOT NULL CHECK (tile IN ('.', '@', 'S')),
    UNIQUE (row_no, col_no)
);

INSERT INTO day_10.cells (cell_no, region_no, row_no, col_no, tile)
SELECT
    row_number() OVER (ORDER BY lines.line_no, chars.col_no),
    lines.region_no,
    lines.line_no,
    chars.col_no,
    chars.tile
FROM (
    SELECT
        line_no,
        line_text,
        1 + count(*) FILTER (WHERE line_text = '') OVER (ORDER BY line_no) AS region_no
    FROM day_10.raw
) AS lines
CROSS JOIN LATERAL regexp_split_to_table(lines.line_text, '') WITH ORDINALITY AS chars(tile, col_no)
WHERE lines.line_text <> ''
    AND chars.tile <> '#';

-- Each pair of neighbouring open tiles, once in each direction.
CREATE TABLE day_10.links (
    cell_no   integer REFERENCES day_10.cells,
    next_cell integer REFERENCES day_10.cells,
    PRIMARY KEY (cell_no, next_cell)
);

INSERT INTO day_10.links (cell_no, next_cell)
SELECT cell.cell_no, next.cell_no
FROM day_10.cells AS cell
CROSS JOIN (VALUES (-1, 0), (1, 0), (0, -1), (0, 1)) AS dir(row_step, col_step)
JOIN day_10.cells AS next
    ON  next.row_no = cell.row_no + dir.row_step
    AND next.col_no = cell.col_no + dir.col_step;

-- Where each instruction takes a robot from each open tile: onto the
-- neighbouring tile, or nowhere when a crystal is in the way.
CREATE TABLE day_10.moves (
    cell_no   integer REFERENCES day_10.cells,
    dir       text    CHECK (dir IN ('U', 'D', 'L', 'R')),
    next_cell integer NOT NULL REFERENCES day_10.cells,
    PRIMARY KEY (cell_no, dir)
);

INSERT INTO day_10.moves (cell_no, dir, next_cell)
SELECT cell.cell_no, dir.dir, coalesce(next.cell_no, cell.cell_no)
FROM day_10.cells AS cell
CROSS JOIN (VALUES ('U', -1, 0), ('D', 1, 0), ('L', 0, -1), ('R', 0, 1)) AS dir(dir, row_step, col_step)
LEFT JOIN day_10.cells AS next
    ON  next.row_no = cell.row_no + dir.row_step
    AND next.col_no = cell.col_no + dir.col_step;

-- To step backwards: which tiles an instruction takes onto a given tile.
CREATE INDEX ON day_10.moves (next_cell, dir);

-- Robots and shelters are numbered from 0 within their region, in reading
-- order, so that a set of a region's shelters fits in an integer bitmask.
CREATE TABLE day_10.robots (
    cell_no   integer PRIMARY KEY REFERENCES day_10.cells,
    region_no integer NOT NULL,
    robot_no  integer NOT NULL,
    UNIQUE (region_no, robot_no)
);

INSERT INTO day_10.robots (cell_no, region_no, robot_no)
SELECT cell_no, region_no, row_number() OVER (PARTITION BY region_no ORDER BY cell_no) - 1
FROM day_10.cells
WHERE tile = '@';

CREATE TABLE day_10.shelters (
    cell_no    integer PRIMARY KEY REFERENCES day_10.cells,
    region_no  integer NOT NULL,
    shelter_no integer NOT NULL CHECK (shelter_no < 31),
    UNIQUE (region_no, shelter_no)
);

INSERT INTO day_10.shelters (cell_no, region_no, shelter_no)
SELECT cell_no, region_no, row_number() OVER (PARTITION BY region_no ORDER BY cell_no) - 1
FROM day_10.cells
WHERE tile = 'S';

-- Every robot needs a shelter of its own.
CREATE TABLE day_10.regions (
    region_no     integer PRIMARY KEY,
    robot_count   integer NOT NULL,
    shelter_count integer NOT NULL,
    CHECK (shelter_count >= robot_count)
);

INSERT INTO day_10.regions (region_no, robot_count, shelter_count)
SELECT
    region_no,
    count(*) FILTER (WHERE tile = '@'),
    count(*) FILTER (WHERE tile = 'S')
FROM day_10.cells
GROUP BY region_no;

-- PostgreSQL has sum but no product aggregate.
CREATE AGGREGATE day_10.product(numeric) (
    SFUNC    = numeric_mul,
    STYPE    = numeric,
    INITCOND = '1'
);
