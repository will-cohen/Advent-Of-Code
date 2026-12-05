-- Day 5, Part 1: sum every distinct value reachable in at most three presses.
WITH RECURSIVE reachable(display_value, press_count) AS (
    -- The screen starts at 0 with no buttons pressed.
    SELECT 0::bigint, 0

    UNION

    -- Press every button from every value found at the previous depth. UNION
    -- (not UNION ALL) drops duplicate (value, depth) states so they are only
    -- expanded once.
    SELECT
        CASE buttons.kind
            -- Appending to 0 replaces it, which is exactly the numeric value
            -- of the concatenated digits.
            WHEN 'append'   THEN (reachable.display_value::text || buttons.operand_a)::bigint
            WHEN 'multiply' THEN reachable.display_value * buttons.operand_a::bigint
            -- Displayed values are non-negative, so integer division rounds down.
            WHEN 'divide'   THEN reachable.display_value / buttons.operand_a::bigint
            -- Casting back to a number drops any leading zeros the
            -- replacement creates.
            WHEN 'replace'  THEN replace(
                reachable.display_value::text,
                buttons.operand_a,
                buttons.operand_b
            )::bigint
            -- The octal digits are read back as a decimal number.
            WHEN 'oct'      THEN to_oct(reachable.display_value)::bigint
            -- Dropping the rightmost digit leaves 0 for a single digit.
            WHEN 'bksp'     THEN reachable.display_value / 10
        END,
        reachable.press_count + 1
    FROM reachable
    CROSS JOIN day_05.buttons AS buttons
    WHERE reachable.press_count < 3
)
SELECT SUM(DISTINCT reachable.display_value) AS answer
FROM reachable;
