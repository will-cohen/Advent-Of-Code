-- Day 22: Wizard Simulator 20XX.
-- Optional Player Hit Points and Player Mana lines make the canonical examples runnable;
-- puzzle inputs omit them and use the required defaults.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-22/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_22 CASCADE;
CREATE SCHEMA day_22;
CREATE TABLE day_22.raw (line text NOT NULL);
COPY day_22.raw (line) FROM :'input_path';

-- Parse boss stats and optional player starting stats from labeled input lines.
CREATE TABLE day_22.combat AS
SELECT
    COALESCE(max((match)[1]::integer) FILTER (WHERE line LIKE 'Player Hit Points:%'), 50) AS player_hit_points,
    COALESCE(max((match)[1]::integer) FILTER (WHERE line LIKE 'Player Mana:%'), 500) AS player_mana,
    max((match)[1]::integer) FILTER (
        WHERE line LIKE 'Boss Hit Points:%' OR line LIKE 'Hit Points:%'
    ) AS boss_hit_points,
    max((match)[1]::integer) FILTER (
        WHERE line LIKE 'Boss Damage:%' OR line LIKE 'Damage:%'
    ) AS boss_damage
FROM (
    SELECT line, regexp_match(line, ':\s*(\d+)$') AS match
    FROM day_22.raw
) AS parsed;

DO $$
BEGIN
    IF (SELECT count(*) FROM day_22.combat
        WHERE player_hit_points > 0 AND player_mana >= 0
          AND boss_hit_points > 0 AND boss_damage >= 0) <> 1 THEN
        RAISE EXCEPTION 'day_22: expected positive boss/player hit points and valid mana/damage';
    END IF;
    IF (SELECT count(*) FROM day_22.raw
        WHERE line LIKE 'Boss Hit Points:%' OR line LIKE 'Hit Points:%') <> 1
       OR (SELECT count(*) FROM day_22.raw
        WHERE line LIKE 'Boss Damage:%' OR line LIKE 'Damage:%') <> 1 THEN
        RAISE EXCEPTION 'day_22: expected exactly one boss hit point and damage line';
    END IF;
END
$$;
COMMIT;
