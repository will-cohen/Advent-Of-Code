-- Day 8, Part 2: generate the password 100000000000000 letters further on.
--
-- The string is far too long to build, so trace each password letter back to
-- the seed instead. After step N the string has s + N(N+1)/2 letters, where s
-- is the seed length. A position p past the seed was added by the first step N
-- whose string reaches p; it is the j-th letter of that step's block, where
-- j = p - (s + (N-1)N/2). The block is letters N .. 2N-1 reversed, so its j-th
-- letter is a copy of letter 2N - j. Repeat until p falls inside the seed.
-- Each trace step shrinks p to about 2 * sqrt(2p), so few steps are needed.
WITH RECURSIVE trace(letter_no, position) AS (
    SELECT letter_no, params.password_start + 100000000000000 + letter_no - 1
    FROM day_08.params AS params
    CROSS JOIN generate_series(1, params.password_length) AS letters(letter_no)

    UNION ALL

    SELECT trace.letter_no, 2 * step.n - (trace.position - (step.s + (step.n - 1) * step.n / 2))
    FROM trace
    CROSS JOIN day_08.params AS params
    CROSS JOIN LATERAL (
        SELECT length(params.seed) AS s
    ) AS seed
    -- Smallest N with s + N(N+1)/2 >= p: from the quadratic formula, then
    -- nudged by one either way in case the square root rounded badly.
    CROSS JOIN LATERAL (
        SELECT ceil((sqrt(8 * (trace.position - seed.s)::numeric + 1) - 1) / 2)::bigint AS n0
    ) AS estimate
    CROSS JOIN LATERAL (
        SELECT
            seed.s,
            estimate.n0
                + CASE WHEN seed.s + estimate.n0 * (estimate.n0 + 1) / 2 < trace.position THEN 1 ELSE 0 END
                - CASE WHEN estimate.n0 > 1
                        AND seed.s + (estimate.n0 - 1) * estimate.n0 / 2 >= trace.position THEN 1 ELSE 0 END
                AS n
    ) AS step
    WHERE trace.position > seed.s
)
SELECT string_agg(substr(params.seed, trace.position::integer, 1), '' ORDER BY trace.letter_no) AS password
FROM trace
CROSS JOIN day_08.params AS params
WHERE trace.position <= length(params.seed);
