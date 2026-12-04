-- Day 21: RPG Simulator 20XX.
-- Run with make init YEAR=2015 DAY=21 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-21/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_21 CASCADE;
CREATE SCHEMA day_21;
CREATE TABLE day_21.raw (line text NOT NULL);
COPY day_21.raw (line) FROM :'input_path';

-- Store the boss statistics parsed from the three labeled input lines.
CREATE TABLE day_21.boss AS
SELECT
    max((match)[1]::integer) FILTER (WHERE line LIKE 'Hit Points:%') AS hit_points,
    max((match)[1]::integer) FILTER (WHERE line LIKE 'Damage:%') AS damage,
    max((match)[1]::integer) FILTER (WHERE line LIKE 'Armor:%') AS armor
FROM (
    SELECT line, regexp_match(line, ':\s*(\d+)$') AS match
    FROM day_21.raw
) AS parsed;

-- Encode the shop inventory as rows so the loadout SQL can combine categories.
CREATE TABLE day_21.items (
    name text PRIMARY KEY,
    category text NOT NULL CHECK (category IN ('weapon', 'armor', 'ring')),
    cost integer NOT NULL,
    damage integer NOT NULL,
    armor integer NOT NULL
);
INSERT INTO day_21.items (name, category, cost, damage, armor) VALUES
    ('Dagger', 'weapon', 8, 4, 0), ('Shortsword', 'weapon', 10, 5, 0),
    ('Warhammer', 'weapon', 25, 6, 0), ('Longsword', 'weapon', 40, 7, 0),
    ('Greataxe', 'weapon', 74, 8, 0),
    ('No armor', 'armor', 0, 0, 0), ('Leather', 'armor', 13, 0, 1),
    ('Chainmail', 'armor', 31, 0, 2), ('Splintmail', 'armor', 53, 0, 3),
    ('Bandedmail', 'armor', 75, 0, 4), ('Platemail', 'armor', 102, 0, 5),
    ('Damage +1', 'ring', 25, 1, 0), ('Damage +2', 'ring', 50, 2, 0),
    ('Damage +3', 'ring', 100, 3, 0), ('Defense +1', 'ring', 20, 0, 1),
    ('Defense +2', 'ring', 40, 0, 2), ('Defense +3', 'ring', 80, 0, 3);

DO $$
BEGIN
    IF (SELECT count(*) FROM day_21.boss WHERE hit_points > 0 AND damage >= 0 AND armor >= 0) <> 1 THEN
        RAISE EXCEPTION 'day_21: expected positive hit points and nonnegative damage/armor';
    END IF;
END
$$;
COMMIT;
