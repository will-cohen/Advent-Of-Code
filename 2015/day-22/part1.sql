-- Day 22, Part 1: search spell sequences and minimize mana spent on a winning fight.
WITH RECURSIVE
-- Each row is the start of a player turn. Timers are zero when their effect is inactive.
fight (
    player_hp, mana, boss_hp, shield_timer, poison_timer, recharge_timer,
    mana_spent, turns
) AS (
    SELECT player_hit_points, player_mana, boss_hit_points, 0, 0, 0, 0, 0
    FROM day_22.combat

    UNION ALL

    -- Resolve the player's start-of-turn effects, choose a legal spell, then resolve
    -- the boss turn. LATERAL stages make each combat phase's inputs explicit.
    SELECT
        boss_turn.player_hp,
        boss_turn.mana,
        boss_turn.boss_hp,
        boss_turn.shield_timer,
        boss_turn.poison_timer,
        boss_turn.recharge_timer,
        spell_cast.mana_spent,
        previous.turns + 1
    FROM fight AS previous
    CROSS JOIN day_22.combat AS stats
    CROSS JOIN LATERAL (
        SELECT
            previous.player_hp,
            previous.mana,
            previous.boss_hp,
            previous.shield_timer,
            previous.poison_timer,
            previous.recharge_timer
    ) AS before_player
    CROSS JOIN LATERAL (
        SELECT
            before_player.player_hp,
            before_player.mana + CASE WHEN before_player.recharge_timer > 0 THEN 101 ELSE 0 END AS mana,
            before_player.boss_hp - CASE WHEN before_player.poison_timer > 0 THEN 3 ELSE 0 END AS boss_hp,
            greatest(0, before_player.shield_timer - 1) AS shield_timer,
            greatest(0, before_player.poison_timer - 1) AS poison_timer,
            greatest(0, before_player.recharge_timer - 1) AS recharge_timer
    ) AS player_effects
    CROSS JOIN LATERAL (
        SELECT spell.name, spell.cost,
            CASE WHEN spell.name = 'Magic Missile' THEN 4
                 WHEN spell.name = 'Drain' THEN 2 ELSE 0 END AS damage,
            CASE WHEN spell.name = 'Drain' THEN 2 ELSE 0 END AS healing,
            CASE WHEN spell.name = 'Shield' THEN 6 ELSE player_effects.shield_timer END AS shield_timer,
            CASE WHEN spell.name = 'Poison' THEN 6 ELSE player_effects.poison_timer END AS poison_timer,
            CASE WHEN spell.name = 'Recharge' THEN 5 ELSE player_effects.recharge_timer END AS recharge_timer
        FROM (
            SELECT spell.name, spell.cost
            FROM (VALUES
                ('Magic Missile'::text, 53), ('Drain', 73), ('Shield', 113),
                ('Poison', 173), ('Recharge', 229)
            ) AS spell(name, cost)
            WHERE player_effects.boss_hp > 0 AND player_effects.player_hp > 0
              AND player_effects.mana >= spell.cost
              AND NOT (spell.name = 'Shield' AND player_effects.shield_timer > 0)
              AND NOT (spell.name = 'Poison' AND player_effects.poison_timer > 0)
              AND NOT (spell.name = 'Recharge' AND player_effects.recharge_timer > 0)
            UNION ALL
            SELECT 'Effects win', 0
            WHERE player_effects.boss_hp <= 0 AND player_effects.player_hp > 0
        ) AS spell(name, cost)
    ) AS choice
    CROSS JOIN LATERAL (
        SELECT
            player_effects.player_hp + choice.healing AS player_hp,
            player_effects.mana - choice.cost AS mana,
            player_effects.boss_hp - choice.damage AS boss_hp,
            choice.shield_timer,
            choice.poison_timer,
            choice.recharge_timer,
            previous.mana_spent + choice.cost AS mana_spent
    ) AS spell_cast
    CROSS JOIN LATERAL (
        SELECT
            spell_cast.player_hp,
            spell_cast.mana + CASE WHEN spell_cast.recharge_timer > 0 THEN 101 ELSE 0 END AS mana,
            spell_cast.boss_hp - CASE WHEN spell_cast.poison_timer > 0 THEN 3 ELSE 0 END AS boss_hp,
            greatest(0, spell_cast.shield_timer - 1) AS shield_timer,
            greatest(0, spell_cast.poison_timer - 1) AS poison_timer,
            greatest(0, spell_cast.recharge_timer - 1) AS recharge_timer,
            spell_cast.mana_spent
    ) AS boss_effects
    CROSS JOIN LATERAL (
        SELECT
            boss_effects.player_hp - CASE
                WHEN boss_effects.boss_hp > 0 THEN greatest(
                    1,
                    stats.boss_damage - CASE WHEN boss_effects.shield_timer > 0 THEN 7 ELSE 0 END
                )
                ELSE 0
            END AS player_hp,
            boss_effects.mana,
            boss_effects.boss_hp,
            boss_effects.shield_timer,
            boss_effects.poison_timer,
            boss_effects.recharge_timer,
            boss_effects.mana_spent
    ) AS boss_turn
    WHERE previous.player_hp > 0
      AND previous.boss_hp > 0
      -- A bounded search cost prunes paths once they cannot improve the winning-cost range.
      AND previous.mana_spent < 1500
),
-- Bosses killed by an instant spell or by a ticking effect are winning terminal states.
wins AS (
    SELECT mana_spent
    FROM fight
    WHERE boss_hp <= 0 AND player_hp > 0
)
SELECT min(mana_spent) AS least_mana
FROM wins;
