-- Day 19, Part 1: count distinct molecules produced by one replacement.
WITH
-- Each rule is paired with all possible starting positions in the target molecule.
replacement_positions AS (
    SELECT
        rule.source,
        rule.replacement,
        molecule.molecule,
        position.start_at
    FROM day_19.replacements AS rule
    CROSS JOIN day_19.molecule AS molecule
    -- LATERAL positions are generated separately for every rule/molecule pair.
    CROSS JOIN LATERAL generate_series(
        1,
        length(molecule.molecule) - length(rule.source) + 1
    ) AS position(start_at)
    WHERE substr(molecule.molecule, position.start_at, length(rule.source)) = rule.source
),
-- Splice the replacement into the molecule at each matching position.
generated_molecules AS (
    SELECT
        substr(molecule, 1, start_at - 1)
        || replacement
        || substr(molecule, start_at + length(source)) AS molecule
    FROM replacement_positions
)
SELECT count(DISTINCT molecule) AS distinct_molecules
FROM generated_molecules;
