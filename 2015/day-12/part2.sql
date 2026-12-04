-- Day 12, Part 2: exclude every object that directly contains the string "red".
WITH RECURSIVE
-- Carry an exclusion flag down the tree so every value inside a red object is ignored.
json_values(value, ignored) AS (
    SELECT documents.value, false
    FROM day_12.documents AS documents

    UNION ALL

    SELECT
        child.value,
        parent.ignored OR (
            jsonb_typeof(parent.value) = 'object'
            AND EXISTS (
                SELECT 1
                FROM jsonb_each(
                    CASE WHEN jsonb_typeof(parent.value) = 'object'
                         THEN parent.value ELSE '{}'::jsonb END
                ) AS object_member(key, value)
                WHERE object_member.value = '"red"'::jsonb
            )
        ) AS ignored
    FROM json_values AS parent
    -- LATERAL expands each parent into its object values or array elements.
    CROSS JOIN LATERAL (
        SELECT object_child.value
        FROM jsonb_each(
            CASE WHEN jsonb_typeof(parent.value) = 'object'
                 THEN parent.value ELSE '{}'::jsonb END
        ) AS object_child(key, value)

        UNION ALL

        SELECT array_child.value
        FROM jsonb_array_elements(
            CASE WHEN jsonb_typeof(parent.value) = 'array'
                 THEN parent.value ELSE '[]'::jsonb END
        ) AS array_child(value)
    ) AS child
),
-- The exclusion flag applies to numeric descendants, not to the string itself.
numeric_values AS (
    SELECT (value #>> '{}')::numeric AS number
    FROM json_values
    WHERE NOT ignored
      AND jsonb_typeof(value) = 'number'
)
SELECT COALESCE(sum(number), 0) AS total
FROM numeric_values;
