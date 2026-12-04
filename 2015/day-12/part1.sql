-- Day 12, Part 1: sum every numeric value in the JSON document.
WITH RECURSIVE
-- Start at the root and recursively visit every object value and array element.
json_values(value) AS (
    SELECT documents.value
    FROM day_12.documents AS documents

    UNION ALL

    SELECT child.value
    FROM json_values AS parent
    -- LATERAL expands the current JSON value into children that depend on that row.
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
-- Keep JSON number scalars; casting their scalar text preserves integer precision.
numeric_values AS (
    SELECT (value #>> '{}')::numeric AS number
    FROM json_values
    WHERE jsonb_typeof(value) = 'number'
)
SELECT COALESCE(sum(number), 0) AS total
FROM numeric_values;
