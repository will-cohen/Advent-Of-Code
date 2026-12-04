-- Day 4, Part 2: find the lowest positive number whose MD5 starts with six zeroes.
WITH RECURSIVE
-- Search consecutive batches; advance only when the current batch has no match.
search_batches AS (
    SELECT 1::bigint AS batch_start, NULL::bigint AS answer

    UNION ALL

    -- MIN keeps the lowest match in this range; a match prevents later batches.
    SELECT
        CASE
            WHEN batch.match_number IS NULL
                THEN search_batches.batch_start + 100000
            ELSE search_batches.batch_start
        END AS batch_start,
        batch.match_number AS answer
    FROM search_batches
    -- LATERAL computes one aggregate for this recursive row's current range.
    CROSS JOIN LATERAL (
        SELECT MIN(candidate.number) FILTER (
            WHERE md5(secret.secret_key || candidate.number::text) LIKE '000000%'
        ) AS match_number
        FROM day_04.raw AS secret
        -- CROSS JOIN pairs the key with every candidate; LATERAL uses the batch bounds above.
        CROSS JOIN LATERAL generate_series(
            search_batches.batch_start,
            search_batches.batch_start + 99999
        ) AS candidate(number)
    ) AS batch
    WHERE search_batches.answer IS NULL
)
-- The first matching batch contains the globally lowest matching number.
SELECT answer AS number
FROM search_batches
WHERE answer IS NOT NULL
LIMIT 1;
