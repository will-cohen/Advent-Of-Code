-- Day 21, Part 1: find the cheapest loadout that beats the boss.
WITH
-- Limit the weapon choices to the five items that must be equipped.
weapons AS (
    SELECT * FROM day_21.items WHERE category = 'weapon'
),
-- Include the no-armor sentinel so armor remains optional.
armors AS (
    SELECT * FROM day_21.items WHERE category = 'armor'
),
-- The ring table supplies the optional ring combinations below.
rings AS (
    SELECT * FROM day_21.items WHERE category = 'ring'
),
-- Represent all choices of zero, one, or two distinct rings.
ring_loadouts AS (
    SELECT NULL::text AS first_ring, NULL::text AS second_ring,
        0 AS cost, 0 AS damage, 0 AS armor
    UNION ALL
    SELECT rings.name, NULL::text, rings.cost, rings.damage, rings.armor
    FROM rings
    UNION ALL
    SELECT left_ring.name, right_ring.name,
        left_ring.cost + right_ring.cost,
        left_ring.damage + right_ring.damage,
        left_ring.armor + right_ring.armor
    FROM rings AS left_ring
    JOIN rings AS right_ring ON left_ring.name < right_ring.name
),
-- Every valid equipment set has one weapon, one optional armor, and zero to two distinct rings.
-- CROSS JOIN forms every combination across those independent shop categories.
loadouts AS (
    SELECT
        weapon.name AS weapon,
        armor.name AS armor,
        ring_loadouts.first_ring,
        ring_loadouts.second_ring,
        weapon.cost + armor.cost + ring_loadouts.cost AS cost,
        weapon.damage + armor.damage + ring_loadouts.damage AS damage,
        weapon.armor + armor.armor + ring_loadouts.armor AS armor_rating
    FROM weapons AS weapon
    CROSS JOIN armors AS armor
    CROSS JOIN ring_loadouts
),
-- Convert each loadout into attack counts, with a minimum of one damage per attack.
-- The player wins ties because the player attacks first.
fight_outcomes AS (
    SELECT
        loadouts.*,
        ceil(boss.hit_points::numeric / greatest(1, loadouts.damage - boss.armor)) AS player_turns,
        ceil(100::numeric / greatest(1, boss.damage - loadouts.armor_rating)) AS boss_turns
    FROM loadouts
    CROSS JOIN day_21.boss AS boss
)
SELECT weapon, armor, first_ring, second_ring, cost
FROM fight_outcomes
WHERE player_turns <= boss_turns
ORDER BY cost, weapon, armor
LIMIT 1;
