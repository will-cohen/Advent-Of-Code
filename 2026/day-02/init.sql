-- Day 2: Fulminating Farmland
-- Safe to rerun: drops and recreates the day_02 schema.
--
-- The psql variable :data selects the input file (without .dat), e.g.
--   make init YEAR=2026 DAY=02 DATA=example
-- It defaults to data-set when not provided.

\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2026/day-02/' :data '.dat'

DROP SCHEMA IF EXISTS day_02 CASCADE;
CREATE SCHEMA day_02;

-- The input is a single line: the robot's program, one color letter per step.
CREATE TABLE day_02.raw (
    program text NOT NULL CHECK (program ~ '^[roygbv]+$')
);

COPY day_02.raw (program) FROM :'input_path';

-- The repeating waypoint pattern "roygbv", as a lookup of color -> position (0-5).
-- The robot starts at red (position 0) and the pattern repeats every 6 waypoints.
CREATE TABLE day_02.waypoints (
    color    char(1) PRIMARY KEY,
    position int NOT NULL UNIQUE
);

INSERT INTO day_02.waypoints (color, position)
VALUES ('r', 0), ('o', 1), ('y', 2), ('g', 3), ('b', 4), ('v', 5);

-- Split the program into one row per instruction, keeping the step order.
-- regexp_split_to_table with an empty pattern yields one row per character;
-- WITH ORDINALITY adds a 1-based counter column (step) recording each
-- character's position. The function is implicitly a LATERAL join: it is
-- evaluated once per raw row, using that row's program.
CREATE VIEW day_02.instructions AS
SELECT
    steps.step,
    steps.color::char(1) AS color,
    waypoints.position
FROM day_02.raw AS raw
CROSS JOIN LATERAL regexp_split_to_table(raw.program, '') WITH ORDINALITY AS steps (color, step)
JOIN day_02.waypoints AS waypoints
    ON waypoints.color = steps.color::char(1);
