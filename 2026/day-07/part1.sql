-- Day 7, Part 1: find the coordinates of the SHOVEL.
--
-- Resolve locations in rounds. Each round places every location that has an
-- instruction whose references are all placed already, and the search stops
-- once a round places nothing new. Instructions that refer to locations which
-- are never placed are left unresolved.
--
-- A midpoint needs two placed locations at once, and a recursive CTE may read
-- its own previous round only once, so each round carries every placed
-- location in one jsonb map: name -> {"x": ..., "y": ...}.
--
-- Some names have more than one instruction. In the puzzle input only one of
-- them ever resolves (the others refer to locations that are never placed),
-- so DISTINCT ON just picks the instruction that resolved.
WITH RECURSIVE rounds(round_no, placed) AS (
    SELECT 0, '{}'::jsonb

    UNION ALL

    SELECT rounds.round_no + 1, rounds.placed || step.newly_placed
    FROM rounds
    CROSS JOIN LATERAL (
        SELECT jsonb_object_agg(ready.name, jsonb_build_object('x', ready.x, 'y', ready.y))
            AS newly_placed
        FROM (
            SELECT DISTINCT ON (i.name)
                i.name,
                CASE i.kind
                    WHEN 'at'      THEN i.x
                    WHEN 'offset'  THEN (a.pos->>'x')::numeric + i.x
                    WHEN 'between' THEN ((a.pos->>'x')::numeric + (b.pos->>'x')::numeric) / 2
                END AS x,
                CASE i.kind
                    WHEN 'at'      THEN i.y
                    WHEN 'offset'  THEN (a.pos->>'y')::numeric + i.y
                    WHEN 'between' THEN ((a.pos->>'y')::numeric + (b.pos->>'y')::numeric) / 2
                END AS y
            FROM day_07.instructions AS i
            CROSS JOIN LATERAL (SELECT rounds.placed -> i.ref_a AS pos) AS a
            CROSS JOIN LATERAL (SELECT rounds.placed -> i.ref_b AS pos) AS b
            WHERE NOT rounds.placed ? i.name
                AND (i.ref_a IS NULL OR a.pos IS NOT NULL)
                AND (i.ref_b IS NULL OR b.pos IS NOT NULL)
            ORDER BY i.name, i.line_no
        ) AS ready
    ) AS step
    WHERE step.newly_placed IS NOT NULL
),
final AS (
    SELECT placed
    FROM rounds
    ORDER BY round_no DESC
    LIMIT 1
)
SELECT
    trim_scale((placed->'SHOVEL'->>'x')::numeric)
    || ','
    || trim_scale((placed->'SHOVEL'->>'y')::numeric) AS shovel
FROM final;
