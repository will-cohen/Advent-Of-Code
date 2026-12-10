-- Day 6: Obscured Airfield
-- Reload the example with: make init YEAR=2026 DAY=06 DATA=example

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-06/' :data '.dat'

DROP SCHEMA IF EXISTS day_06 CASCADE;
CREATE SCHEMA day_06;

-- Each line is "<light>-<neighbor>[,<neighbor>...]".
CREATE TABLE day_06.raw (
    line_no   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    line_text text NOT NULL CHECK (line_text ~ '^[0-9]+-[0-9]+(,[0-9]+)*$')
);

COPY day_06.raw (line_text) FROM :'input_path';

-- Every light ID that appears anywhere in the manual, as a source or a neighbor.
CREATE TABLE day_06.lights (
    light_id integer PRIMARY KEY
);

INSERT INTO day_06.lights (light_id)
SELECT DISTINCT ids.light_id::integer
FROM day_06.raw AS raw
CROSS JOIN LATERAL regexp_split_to_table(raw.line_text, '[-,]') AS ids(light_id);

-- Wires are undirected, so store each one in both directions: a neighbor
-- lookup then needs only "WHERE light_id = x". The union removes duplicates
-- when the manual lists the same wire from both ends.
CREATE TABLE day_06.wires (
    light_id    integer NOT NULL REFERENCES day_06.lights,
    neighbor_id integer NOT NULL REFERENCES day_06.lights,
    PRIMARY KEY (light_id, neighbor_id),
    CHECK (light_id <> neighbor_id)
);

INSERT INTO day_06.wires (light_id, neighbor_id)
WITH listed AS (
    SELECT
        split_part(raw.line_text, '-', 1)::integer AS light_id,
        neighbors.neighbor_id::integer AS neighbor_id
    FROM day_06.raw AS raw
    CROSS JOIN LATERAL regexp_split_to_table(split_part(raw.line_text, '-', 2), ',')
        AS neighbors(neighbor_id)
)
SELECT light_id, neighbor_id FROM listed
UNION
SELECT neighbor_id, light_id FROM listed;

-- Neighbor count per light: 2 for corners, 3 for edges, 4 for the interior.
CREATE VIEW day_06.degrees AS
SELECT light_id, count(*) AS degree
FROM day_06.wires
GROUP BY light_id;
