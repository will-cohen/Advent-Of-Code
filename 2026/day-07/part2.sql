-- Day 7, Part 2: find the coordinates of the X.
--
-- X is never placed directly. The only instruction that mentions it is
-- "WGD is between X and TDWW", and WGD and TDWW are themselves unplaced, so
-- following instructions forward (as in part 1) never reaches it. Read as
-- equations, though, the instructions pin X down: WGD also lies between TDWW
-- and RHD, so X + TDWW = 2 WGD = TDWW + RHD, giving X = RHD, and so on. In
-- general X depends on most of the input, so solve the whole system with
-- Gauss-Jordan elimination.
--
-- Each step picks one pivot: the not-yet-used equation with the fewest
-- locations, and its alphabetically first location. Every other equation that
-- mentions that location has the pivot subtracted out, so after the step the
-- pivot equation is the only one mentioning it. Equations with one location
-- go first, so the opening steps are part 1's forward resolution.
--
-- Rows stay integer to keep the arithmetic exact: an equation e is replaced by
-- p*e - c*pivot (p and c being the location's coefficients in the pivot and in
-- e), then divided by the gcd of its coefficients and right-hand side.
WITH RECURSIVE elimination(step_no, line_no, pivot, coeffs, rx, ry) AS (
    SELECT 0, line_no, NULL::text, coeffs, rx, ry
    FROM day_07.equations

    UNION ALL

    SELECT
        e.step_no + 1,
        e.line_no,
        CASE WHEN e.line_no = e.p_line_no THEN pv.location ELSE e.pivot END,
        CASE WHEN reduced.coeffs IS NULL THEN e.coeffs ELSE reduced.coeffs END,
        CASE WHEN reduced.coeffs IS NULL THEN e.rx ELSE reduced.rx END,
        CASE WHEN reduced.coeffs IS NULL THEN e.ry ELSE reduced.ry END
    FROM (
        -- Pass the pivot equation to every row: the window puts unused
        -- equations first, the shortest first among them.
        SELECT
            rows.*,
            first_value(rows.is_candidate) OVER pick AS p_is_candidate,
            first_value(rows.line_no)      OVER pick AS p_line_no,
            first_value(rows.coeffs)       OVER pick AS p_coeffs,
            first_value(rows.rx)           OVER pick AS p_rx,
            first_value(rows.ry)           OVER pick AS p_ry
        FROM (
            SELECT
                elimination.*,
                elimination.pivot IS NULL AND elimination.coeffs <> '{}' AS is_candidate,
                (SELECT count(*) FROM jsonb_object_keys(elimination.coeffs)) AS n_terms
            FROM elimination
        ) AS rows
        WINDOW pick AS (ORDER BY rows.is_candidate DESC, rows.n_terms, rows.line_no)
    ) AS e
    CROSS JOIN LATERAL (
        SELECT min(location) AS location
        FROM jsonb_object_keys(e.p_coeffs) AS keys(location)
    ) AS pv
    CROSS JOIN LATERAL (
        SELECT (e.p_coeffs->>pv.location)::numeric AS p, (e.coeffs->>pv.location)::numeric AS c
    ) AS f
    -- Rows other than the pivot that mention the pivot location get
    -- p*e - c*pivot, in lowest terms; every other row is left as it is.
    LEFT JOIN LATERAL (
        WITH combined AS (
            SELECT location, sum(coeff) AS coeff
            FROM (
                SELECT location, f.p * coeff::numeric AS coeff
                FROM jsonb_each_text(e.coeffs) AS t(location, coeff)
                UNION ALL
                SELECT location, -f.c * coeff::numeric
                FROM jsonb_each_text(e.p_coeffs) AS t(location, coeff)
            ) AS terms
            GROUP BY location
            HAVING sum(coeff) <> 0
        ),
        rhs AS (
            SELECT f.p * e.rx - f.c * e.p_rx AS rx, f.p * e.ry - f.c * e.p_ry AS ry
        ),
        divisor AS (
            SELECT nullif(day_07.gcd_all(v), 0) AS d
            FROM (
                SELECT coeff FROM combined
                UNION ALL SELECT rx FROM rhs
                UNION ALL SELECT ry FROM rhs
            ) AS all_values(v)
        )
        SELECT
            coalesce(
                (SELECT jsonb_object_agg(location, coeff / coalesce(divisor.d, 1)) FROM combined),
                '{}'
            ) AS coeffs,
            rhs.rx / coalesce(divisor.d, 1) AS rx,
            rhs.ry / coalesce(divisor.d, 1) AS ry
        FROM rhs, divisor
    ) AS reduced
        ON e.line_no <> e.p_line_no AND f.c IS NOT NULL
    -- Stop once every equation is used or has been reduced to nothing.
    WHERE e.p_is_candidate
),
solved AS (
    SELECT *
    FROM elimination
    WHERE step_no = (SELECT max(step_no) FROM elimination)
)
-- X is known only if its pivot equation names no other location: k X = (rx, ry).
SELECT
    trim_scale(rx / (coeffs->>'X')::numeric)
    || ','
    || trim_scale(ry / (coeffs->>'X')::numeric) AS x
FROM solved
WHERE pivot = 'X'
    AND coeffs - 'X' = '{}';
