-- Day 11, Part 2: count every location ID (any integer, negative included)
-- that the logistics software turns into item number 2026.
--
-- Run the program backwards from 2026, keeping the set of accumulator values
-- that lead to 2026 from the current instruction on. An accumulator value v
-- after an instruction could have come from:
--   * the value the instruction turns into v (v - x for 'acc = acc + x',
--     x - v for 'acc = x - acc'), if the instruction runs for that value:
--     it has no condition, or its condition holds;
--   * v itself, if the instruction has a condition that fails for v, so it
--     is skipped.
--
-- Following single values backwards doubles the work at almost every
-- condition, so the set is kept as an int8multirange instead: sorted,
-- non-overlapping ranges, which PostgreSQL merges whenever they touch. Each
-- instruction then shifts (or flips and shifts) every range, and the
-- condition's half-line splits the set between the two cases with
-- intersection (*), difference (-) and union (+).
WITH RECURSIVE back(instr_no, ids) AS (
    SELECT max(instr_no) + 1, int8multirange(int8range(2026, 2026, '[]'))
    FROM day_11.instructions

    UNION ALL

    SELECT
        instr.instr_no,
        (moved.ids * cond.runs) + (back.ids - cond.runs)
    FROM back
    JOIN day_11.instructions AS instr ON instr.instr_no = back.instr_no - 1
    -- The accumulator values for which the instruction runs. Without a
    -- condition that is every value, and back.ids - cond.runs is empty.
    CROSS JOIN LATERAL (
        SELECT int8multirange(CASE instr.condition
            WHEN '<' THEN int8range(NULL, instr.limit_val)
            WHEN '>' THEN int8range(instr.limit_val + 1, NULL)
            ELSE int8range(NULL, NULL)
        END) AS runs
    ) AS cond
    -- Where each range of back.ids comes from if the instruction runs. Ranges
    -- are half-open [lower, upper), so flipping [lo, hi) about x gives
    -- (x - hi, x - lo], that is [x - hi + 1, x - lo + 1).
    CROSS JOIN LATERAL (
        SELECT coalesce(
            range_agg(CASE instr.op
                WHEN '+' THEN int8range(lower(r) - instr.x, upper(r) - instr.x)
                ELSE int8range(instr.x - upper(r) + 1, instr.x - lower(r) + 1)
            END),
            '{}'::int8multirange
        ) AS ids
        FROM unnest(back.ids) AS r
    ) AS moved
)
-- Every range here is bounded, since the search starts from the single value
-- 2026 and only shifts, flips and trims it. An unbounded range would mean
-- infinitely many IDs and make the sum NULL.
SELECT sum(upper(r) - lower(r)) AS location_ids
FROM back
CROSS JOIN LATERAL unnest(back.ids) AS r
WHERE back.instr_no = 1;
