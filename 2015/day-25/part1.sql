-- Day 25, Part 1: find the code at the requested row and column.
-- Diagonals are numbered row + column - 1; each new diagonal starts after
-- the triangular number of codes in all preceding diagonals.
WITH RECURSIVE
-- Convert the grid coordinate into its one-based position in the code stream.
target_position AS (
    SELECT
        row_number,
        column_number,
        ((row_number::bigint + column_number - 2)
         * (row_number::bigint + column_number - 1)) / 2
            + column_number AS code_index
    FROM day_25.target
),
-- Binary modular exponentiation computes multiplier^(index-1) in logarithmic
-- steps; each multiplication is reduced modulo the code modulus immediately.
modular_power(exponent, result, factor) AS (
    SELECT code_index - 1, 1::bigint, 252533::bigint
    FROM target_position

    UNION ALL

    SELECT
        exponent / 2,
        CASE WHEN exponent % 2 = 1
             THEN (result * factor) % 33554393
             ELSE result
        END,
        (factor * factor) % 33554393
    FROM modular_power
    WHERE exponent > 0
)
SELECT
    (20151125::bigint * result) % 33554393 AS code
FROM modular_power
WHERE exponent = 0;
