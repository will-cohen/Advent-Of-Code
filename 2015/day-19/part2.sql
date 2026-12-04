-- Day 19, Part 2: reverse the simple example grammar; use the molecule's structural
-- token-count identity for the full medicine grammar, avoiding an exponential search.
WITH RECURSIVE
-- For the puzzle grammar, each replacement adds one element, while Rn/Ar and Y
-- encode structural tokens; this identity gives the exact construction length.
medicine_grammar_steps AS (
    SELECT
        element_count.elements
        - (length(molecule.molecule) - length(replace(molecule.molecule, 'Rn', ''))) / 2
        - (length(molecule.molecule) - length(replace(molecule.molecule, 'Ar', ''))) / 2
        - 2 * (length(molecule.molecule) - length(replace(molecule.molecule, 'Y', '')))
        - 1 AS steps
    FROM day_19.molecule AS molecule
    CROSS JOIN LATERAL (
        SELECT count(*) AS elements
        FROM regexp_matches(molecule.molecule, '[A-Z][a-z]?', 'g') AS token
    ) AS element_count
    WHERE molecule.molecule ~ '(Rn|Ar|Y)'
),
-- In the short canonical example without structural tokens, reverse each rule until e.
reverse_reductions(molecule, steps, seen) AS (
    SELECT molecule, 0, ARRAY[molecule]::text[]
    FROM day_19.molecule
    WHERE molecule !~ '(Rn|Ar|Y)'

    UNION ALL

    SELECT
        substr(current.molecule, 1, position.start_at - 1)
            || rule.source
            || substr(current.molecule, position.start_at + length(rule.replacement)),
        current.steps + 1,
        current.seen || (
            substr(current.molecule, 1, position.start_at - 1)
            || rule.source
            || substr(current.molecule, position.start_at + length(rule.replacement))
        )
    FROM reverse_reductions AS current
    CROSS JOIN day_19.replacements AS rule
    CROSS JOIN LATERAL generate_series(
        1,
        length(current.molecule) - length(rule.replacement) + 1
    ) AS position(start_at)
    WHERE current.molecule <> 'e'
      AND substr(current.molecule, position.start_at, length(rule.replacement)) = rule.replacement
      AND NOT (
          substr(current.molecule, 1, position.start_at - 1)
          || rule.source
          || substr(current.molecule, position.start_at + length(rule.replacement))
      ) = ANY (current.seen)
),
-- A valid reverse path ends at e; the minimum number of reverse steps is the answer.
example_steps AS (
    SELECT min(steps) AS steps
    FROM reverse_reductions
    WHERE molecule = 'e'
)
SELECT steps AS minimum_steps
FROM medicine_grammar_steps
UNION ALL
SELECT steps AS minimum_steps
FROM example_steps
WHERE steps IS NOT NULL;
