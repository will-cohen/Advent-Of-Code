-- Day 7, Part 1: resolve the circuit and report the signal on wire a.
WITH RECURSIVE
-- Add one wire per step once its source operands have signals.
circuit_values(step, signals) AS (
    SELECT 0, '{}'::jsonb

    UNION ALL

    SELECT
        previous.step + 1,
        previous.signals || jsonb_build_object(
            next_instruction.output_wire,
            next_instruction.signal
        )
    FROM circuit_values AS previous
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
-- The final recursive state contains every wire reachable from the input sources.
SELECT (signals ->> 'a')::bigint AS signal_on_a
FROM circuit_values
WHERE signals ? 'a'
ORDER BY step DESC
LIMIT 1;
