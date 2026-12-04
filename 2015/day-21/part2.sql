-- Day 21, Part 2: find the most expensive loadout that still loses.
WITH
-- Enumerate every allowed selection of no rings, one ring, or two distinct rings.
ring_loadouts AS (
    SELECT NULL::text AS first_ring, NULL::text AS second_ring,
        0 AS cost, 0 AS damage, 0 AS armor
    UNION ALL
    SELECT ring.name, NULL::text, ring.cost, ring.damage, ring.armor
    FROM day_21.items AS ring
    WHERE ring.category = 'ring'
    UNION ALL
    SELECT left_ring.name, right_ring.name,
        left_ring.cost + right_ring.cost,
        left_ring.damage + right_ring.damage,
        left_ring.armor + right_ring.armor
    FROM day_21.items AS left_ring
    JOIN day_21.items AS right_ring ON left_ring.name < right_ring.name
    WHERE left_ring.category = 'ring' AND right_ring.category = 'ring'
),
-- CROSS JOIN forms each legal combination of weapon, armor, and ring selection.
loadouts AS (
    SELECT
        weapon.name AS weapon,
        armor.name AS armor,
        ring_loadouts.first_ring,
        ring_loadouts.second_ring,
        weapon.cost + armor.cost + ring_loadouts.cost AS cost,
        weapon.damage + armor.damage + ring_loadouts.damage AS damage,
        weapon.armor + armor.armor + ring_loadouts.armor AS armor_rating
    FROM day_21.items AS weapon
    CROSS JOIN day_21.items AS armor
    CROSS JOIN ring_loadouts
    WHERE weapon.category = 'weapon' AND armor.category = 'armor'
),
-- The player attacks first; an equal number of attacks therefore wins for the player.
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
WHERE player_turns > boss_turns
ORDER BY cost DESC, weapon, armor
LIMIT 1;
