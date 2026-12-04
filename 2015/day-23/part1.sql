-- Day 23, Part 1: execute the program with both registers initially zero.
-- The recursive CTE holds the complete machine state after each instruction;
-- joining the current program counter to the instruction table makes execution
-- stop naturally when the next counter is outside the program.
WITH RECURSIVE execution(step, program_counter, register_a, register_b) AS (
    SELECT 0, 1, 0::bigint, 0::bigint

    UNION ALL

    SELECT
        execution.step + 1,
        CASE instruction.opcode
            WHEN 'jmp' THEN execution.program_counter + instruction.offset
            WHEN 'jie' THEN
                CASE WHEN selected_register.value % 2 = 0
                     THEN execution.program_counter + instruction.offset
                     ELSE execution.program_counter + 1
                END
            WHEN 'jio' THEN
                CASE WHEN selected_register.value = 1
                     THEN execution.program_counter + instruction.offset
                     ELSE execution.program_counter + 1
                END
            ELSE execution.program_counter + 1
        END,
        CASE
            WHEN instruction.register_name = 'a' THEN
                CASE instruction.opcode
                    WHEN 'hlf' THEN execution.register_a / 2
                    WHEN 'tpl' THEN execution.register_a * 3
                    WHEN 'inc' THEN execution.register_a + 1
                    ELSE execution.register_a
                END
            ELSE execution.register_a
        END,
        CASE
            WHEN instruction.register_name = 'b' THEN
                CASE instruction.opcode
                    WHEN 'hlf' THEN execution.register_b / 2
                    WHEN 'tpl' THEN execution.register_b * 3
                    WHEN 'inc' THEN execution.register_b + 1
                    ELSE execution.register_b
                END
            ELSE execution.register_b
        END
    FROM execution
    JOIN day_23.instructions AS instruction
      ON instruction.line_no = execution.program_counter
    CROSS JOIN LATERAL (
        -- CROSS JOIN attaches the lookup's one-row result to the current
        -- state. LATERAL lets that lookup read the current registers, so
        -- jie/jio inspect the register named by the instruction.
        SELECT CASE instruction.register_name
                   WHEN 'a' THEN execution.register_a
                   WHEN 'b' THEN execution.register_b
               END AS value
    ) AS selected_register
)
SELECT register_b AS value_in_register_b
FROM execution
WHERE NOT EXISTS (
    SELECT 1
    FROM day_23.instructions
    WHERE line_no = execution.program_counter
);
