-- Day 7, Part 2: replace wire b with part 1's signal on a, then resolve the circuit again.
WITH RECURSIVE
-- Resolve the original circuit so its signal on a can be used as the new input for b.
part1_values(step, signals) AS (
    SELECT 0, '{}'::jsonb

    UNION ALL

    SELECT
        previous.step + 1,
        previous.signals || jsonb_build_object(
            next_instruction.output_wire,
            next_instruction.signal
        )
    FROM part1_values AS previous
    CROSS JOIN LATERAL (
        -- Pick the next unresolved instruction whose inputs are all available.
        SELECT
            instruction.output_wire,
            CASE instruction.operation
                WHEN 'ASSIGN' THEN left_value.signal
                WHEN 'NOT' THEN 65535 # left_value.signal
                WHEN 'AND' THEN left_value.signal & right_value.signal
                WHEN 'OR' THEN left_value.signal | right_value.signal
                WHEN 'LSHIFT' THEN (left_value.signal << right_value.signal::integer) & 65535
                WHEN 'RSHIFT' THEN left_value.signal >> right_value.signal::integer
            END AS signal
        FROM day_07.instructions AS instruction
        CROSS JOIN LATERAL (
            SELECT CASE
                WHEN instruction.operand_a ~ '^[0-9]+$'
                    THEN instruction.operand_a::bigint
                ELSE (previous.signals ->> instruction.operand_a)::bigint
            END AS signal
        ) AS left_value
        LEFT JOIN LATERAL (
            SELECT CASE
                WHEN instruction.operand_b ~ '^[0-9]+$'
                    THEN instruction.operand_b::bigint
                ELSE (previous.signals ->> instruction.operand_b)::bigint
            END AS signal
        ) AS right_value ON instruction.operand_b IS NOT NULL
        WHERE NOT (previous.signals ? instruction.output_wire)
          AND (
              instruction.operand_a ~ '^[0-9]+$'
              OR previous.signals ? instruction.operand_a
          )
          AND (
              instruction.operand_b IS NULL
              OR instruction.operand_b ~ '^[0-9]+$'
              OR previous.signals ? instruction.operand_b
          )
        ORDER BY instruction.instruction_no
        LIMIT 1
    ) AS next_instruction
),
-- Capture the original result for wire a as the replacement signal for wire b.
part1_answer AS (
    SELECT (signals ->> 'a')::bigint AS signal
    FROM part1_values
    WHERE signals ? 'a'
    ORDER BY step DESC
    LIMIT 1
),
-- Seed the second pass with b already resolved, overriding its original instruction.
part2_values(step, signals) AS (
    SELECT 0, jsonb_build_object('b', signal)
    FROM part1_answer

    UNION ALL

    SELECT
        previous.step + 1,
        previous.signals || jsonb_build_object(
            next_instruction.output_wire,
            next_instruction.signal
        )
    FROM part2_values AS previous
    CROSS JOIN LATERAL (
        -- Pick the next unresolved instruction whose inputs are all available.
        SELECT
            instruction.output_wire,
            CASE instruction.operation
                WHEN 'ASSIGN' THEN left_value.signal
                WHEN 'NOT' THEN 65535 # left_value.signal
                WHEN 'AND' THEN left_value.signal & right_value.signal
                WHEN 'OR' THEN left_value.signal | right_value.signal
                WHEN 'LSHIFT' THEN (left_value.signal << right_value.signal::integer) & 65535
                WHEN 'RSHIFT' THEN left_value.signal >> right_value.signal::integer
            END AS signal
        FROM day_07.instructions AS instruction
        CROSS JOIN LATERAL (
            SELECT CASE
                WHEN instruction.operand_a ~ '^[0-9]+$'
                    THEN instruction.operand_a::bigint
                ELSE (previous.signals ->> instruction.operand_a)::bigint
            END AS signal
        ) AS left_value
        LEFT JOIN LATERAL (
            SELECT CASE
                WHEN instruction.operand_b ~ '^[0-9]+$'
                    THEN instruction.operand_b::bigint
                ELSE (previous.signals ->> instruction.operand_b)::bigint
            END AS signal
        ) AS right_value ON instruction.operand_b IS NOT NULL
        WHERE NOT (previous.signals ? instruction.output_wire)
          AND (
              instruction.operand_a ~ '^[0-9]+$'
              OR previous.signals ? instruction.operand_a
          )
          AND (
              instruction.operand_b IS NULL
              OR instruction.operand_b ~ '^[0-9]+$'
              OR previous.signals ? instruction.operand_b
          )
        ORDER BY instruction.instruction_no
        LIMIT 1
    ) AS next_instruction
)
-- The final recursive state contains every wire reachable from the overridden input.
SELECT (signals ->> 'a')::bigint AS signal_on_a
FROM part2_values
WHERE signals ? 'a'
ORDER BY step DESC
LIMIT 1;
