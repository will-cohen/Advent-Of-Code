-- Day 16, Part 1: find the Sue whose remembered values match the MFCSAM exactly.
WITH
-- Keep Sues having at least one remembered value that contradicts the reference.
contradictory_sues AS (
    SELECT DISTINCT attribute.sue_no
    FROM day_16.attributes AS attribute
    JOIN day_16.reference_properties AS reference USING (property)
    WHERE attribute.value <> reference.value
),
-- Unreported properties are unknown, so only explicit contradictions eliminate a Sue.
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
