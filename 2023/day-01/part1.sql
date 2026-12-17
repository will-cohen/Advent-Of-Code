-- Day 1, Part 1: combine each line's first and last numeric digit, then sum.

-- Extract the first digit from the line and the last digit by searching its
-- reversed text; the digit itself is unchanged by reversing the line.
WITH calibration_digits AS (
    SELECT
        line_no,
        substring(calibration FROM '[0-9]')::integer AS first_digit,
        substring(reverse(calibration) FROM '[0-9]')::integer AS last_digit
    FROM day_01.raw
)
SELECT SUM(first_digit * 10 + last_digit) AS calibration_sum
FROM calibration_digits;
