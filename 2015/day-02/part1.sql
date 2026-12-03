-- Day 2, Part 1: wrapping paper is the box's surface area plus the area of
-- its smallest side. Cast dimensions to bigint before multiplying to avoid
-- overflowing integer arithmetic.
WITH paper_per_present AS (
    -- Calculate the six-face surface area and the smallest face for each box.
    SELECT
        2 * (
            presents.length::bigint * presents.width
            + presents.width::bigint * presents.height
            + presents.height::bigint * presents.length
        )
        + LEAST(
            presents.length::bigint * presents.width,
            presents.width::bigint * presents.height,
            presents.height::bigint * presents.length
        ) AS square_feet
    FROM day_02.presents AS presents
)
SELECT SUM(square_feet) AS total_wrapping_paper
FROM paper_per_present;
