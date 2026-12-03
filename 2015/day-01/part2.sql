-- Day 1, Part 2: find the 1-based position of the first instruction that
-- puts Santa on floor -1 (the first basement level).

-- Running floor after each instruction.
WITH floors AS (
    SELECT
        position,
        -- SUM(...) OVER (ORDER BY line_no, position) is a window function: it keeps
        -- every row and attaches the total of all floor changes up to and
        -- including the current instruction. Santa starts on floor 0, so that
        -- running total is the floor he is on after this instruction.
        SUM(floor_change) OVER (ORDER BY line_no, position) AS floor
    FROM day_01.instructions
)
SELECT MIN(position) AS first_basement_position
FROM floors
WHERE floor = -1;
