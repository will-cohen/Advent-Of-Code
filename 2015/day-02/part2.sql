-- Day 2, Part 2: ribbon is the smallest face perimeter plus the present's
-- volume for its bow. Cast dimensions to bigint before arithmetic to avoid
-- overflowing integer calculations.
WITH ribbon_per_present AS (
    -- The smallest of the three face perimeters wraps the box; the volume
    -- supplies the bow length.
    SELECT
        LEAST(
            2 * (presents.length::bigint + presents.width),
            2 * (presents.width::bigint + presents.height),
            2 * (presents.height::bigint + presents.length)
        )
        + presents.length::bigint * presents.width * presents.height
            AS feet_of_ribbon
    FROM day_02.presents AS presents
)
SELECT SUM(feet_of_ribbon) AS total_ribbon
FROM ribbon_per_present;
