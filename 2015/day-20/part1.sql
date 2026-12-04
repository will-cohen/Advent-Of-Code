-- Day 20, Part 1: find the first house receiving at least the target number of presents.
WITH
-- Elf 1 alone gives a simple safe bound; prime-power candidates tighten it while
-- remaining provably safe because all divisors of each candidate house are counted.
simple_bound AS (
    SELECT presents, ceil(presents / 10.0)::bigint AS last_house
    FROM day_20.target
),
prime_exponents AS (
    SELECT power(2::numeric, two_power) AS power_of_two,
        power(3::numeric, three_power) AS power_of_three,
        power(5::numeric, five_power) AS power_of_five,
        power(2::numeric, two_power + 1) - 1 AS sum_two_divisors,
        (power(3::numeric, three_power + 1) - 1) / 2 AS sum_three_divisors,
        (power(5::numeric, five_power + 1) - 1) / 4 AS sum_five_divisors
    -- CROSS JOIN enumerates candidate exponents for each of the three prime factors.
    FROM generate_series(0, 31) AS two(two_power)
    CROSS JOIN generate_series(0, 20) AS three(three_power)
    CROSS JOIN generate_series(0, 14) AS five(five_power)
),
-- The multiplicative divisor sum for 2^a * 3^b * 5^c proves this house is sufficient.
safe_candidates AS (
    SELECT
        power_of_two * power_of_three * power_of_five AS house
    FROM prime_exponents
    CROSS JOIN simple_bound
    WHERE power_of_two * power_of_three * power_of_five <= simple_bound.last_house
      AND 10 * sum_two_divisors * sum_three_divisors * sum_five_divisors
          >= simple_bound.presents
),
search_bound AS (
    SELECT COALESCE(min(safe_candidates.house), simple_bound.last_house)::bigint AS last_house
    FROM simple_bound
    LEFT JOIN safe_candidates ON true
    GROUP BY simple_bound.last_house
),
-- Generate each divisor pair once. For house d*q, both elf d and elf q visit it;
-- this roughly halves the sieve rows compared with enumerating every elf visit.
divisor_pairs AS (
    SELECT
        divisor.number AS lower_divisor,
        multiple.number AS upper_divisor,
        divisor.number * multiple.number AS house
    FROM search_bound AS bound
    -- LATERAL generates each paired divisor q for the current lower divisor d.
    CROSS JOIN LATERAL generate_series(
        1, floor(sqrt(bound.last_house::numeric))::integer
    ) AS divisor(number)
    CROSS JOIN LATERAL generate_series(
        divisor.number,
        bound.last_house / divisor.number
    ) AS multiple(number)
),
-- Sum paired divisors; a square has only one copy of its repeated divisor.
house_totals AS (
    SELECT house,
        sum(10::bigint * (
            lower_divisor + CASE WHEN lower_divisor = upper_divisor THEN 0 ELSE upper_divisor END
        )) AS presents
    FROM divisor_pairs
    GROUP BY house
),
-- Rank eligible homes in numeric order to select the lowest one.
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
