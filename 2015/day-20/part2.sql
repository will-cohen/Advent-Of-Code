-- Day 20, Part 2: each elf visits only its first 50 houses and delivers 11 per visit.
WITH
-- Elf 1 still guarantees the threshold by this safe upper bound.
search_bound AS (
    SELECT ceil(presents / 11.0)::integer AS last_house
    FROM day_20.target
),
-- Pair divisors d <= q for house d*q. A contribution from elf q is valid when
-- d <= 50; the paired contribution from elf d is valid only when q <= 50.
divisor_pairs AS (
    SELECT
        divisor.number AS lower_divisor,
        multiple.number AS upper_divisor,
        divisor.number * multiple.number AS house
    FROM search_bound AS bound
    -- LATERAL generates the possible paired divisor for the current small divisor.
    CROSS JOIN LATERAL generate_series(
        1, LEAST(50, floor(sqrt(bound.last_house::numeric))::integer)
    ) AS divisor(number)
    CROSS JOIN LATERAL generate_series(
        divisor.number,
        bound.last_house / divisor.number
    ) AS multiple(number)
),
-- Count only divisors whose corresponding elf has not exceeded its 50-house limit.
house_totals AS (
    SELECT house,
        sum(11::bigint * (
            CASE WHEN upper_divisor <= 50 THEN lower_divisor ELSE 0 END
            + CASE WHEN lower_divisor < upper_divisor THEN upper_divisor ELSE 0 END
        )) AS presents
    FROM divisor_pairs
    GROUP BY house
),
-- Select the first eligible house after ordering candidate houses.
eligible_houses AS (
    SELECT house_totals.house, house_totals.presents,
        row_number() OVER (ORDER BY house_totals.house) AS house_order
    FROM house_totals
    CROSS JOIN day_20.target
    WHERE house_totals.presents >= target.presents
)
SELECT house, presents
FROM eligible_houses
WHERE house_order = 1;
