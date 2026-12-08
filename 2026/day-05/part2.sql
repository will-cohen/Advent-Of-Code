-- Day 5, Part 2: sum every distinct value reachable with any number of
-- presses on a screen limited to four digits.
WITH RECURSIVE reachable(display_value) AS (
    -- The screen starts at 0.
    SELECT 0::numeric

    UNION

    -- Press every button from every newly reached value. Recursive UNION
    -- discards rows already produced at any earlier step, so each value is
    -- expanded once and the search stops when nothing new appears.
    SELECT next_values.display_value
    FROM reachable
    CROSS JOIN day_05.buttons AS buttons
    -- numeric avoids overflow before the limit check: a replacement or append
    -- on a four-digit value can produce a very long number.
    CROSS JOIN LATERAL (
        SELECT CASE buttons.kind
            -- Appending to 0 replaces it, which is exactly the numeric value
            -- of the concatenated digits.
            WHEN 'append'   THEN (reachable.display_value::text || buttons.operand_a)::numeric
            WHEN 'multiply' THEN reachable.display_value * buttons.operand_a::numeric
            -- div truncates, which rounds down for non-negative values.
            WHEN 'divide'   THEN div(reachable.display_value, buttons.operand_a::numeric)
            -- Casting back to a number drops any leading zeros the
            -- replacement creates.
            WHEN 'replace'  THEN replace(
                reachable.display_value::text,
                buttons.operand_a,
                buttons.operand_b
            )::numeric
            -- The octal digits are read back as a decimal number.
            WHEN 'oct'      THEN to_oct(reachable.display_value::bigint)::numeric
            -- Dropping the rightmost digit leaves 0 for a single digit.
            WHEN 'bksp'     THEN div(reachable.display_value, 10)
        END AS display_value
    ) AS next_values
    -- A press that would exceed four digits does nothing, leaving a value
    -- that is already reachable, so it adds nothing new.
    WHERE next_values.display_value <= 9999
)
SELECT SUM(reachable.display_value) AS answer
FROM reachable;
