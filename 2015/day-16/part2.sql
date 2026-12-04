-- Day 16, Part 2: apply the retroencabulator's greater-than / less-than readings.
WITH
-- Keep Sues having a remembered value that violates the revised comparison rules.
contradictory_sues AS (
    SELECT DISTINCT attribute.sue_no
    FROM day_16.attributes AS attribute
    JOIN day_16.reference_properties AS reference USING (property)
    WHERE CASE attribute.property
        WHEN 'cats' THEN attribute.value <= reference.value
        WHEN 'trees' THEN attribute.value <= reference.value
        WHEN 'pomeranians' THEN attribute.value >= reference.value
        WHEN 'goldfish' THEN attribute.value >= reference.value
        ELSE attribute.value <> reference.value
    END
),
-- Missing attributes stay unknown; only values we remember can disqualify a Sue.
matching_sues AS (
    SELECT sue.sue_no
    FROM day_16.sues AS sue
    WHERE NOT EXISTS (
        SELECT 1
        FROM contradictory_sues AS contradiction
        WHERE contradiction.sue_no = sue.sue_no
    )
)
-- Return all matching numbers in input order.
SELECT sue_no
FROM matching_sues
ORDER BY sue_no;
