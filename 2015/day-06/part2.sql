-- Day 6, Part 2: calculate the total brightness after applying every instruction.
WITH
-- Each instruction boundary splits one coordinate into intervals with identical behavior.
x_boundaries AS (
    SELECT 0 AS coordinate
    UNION
    SELECT 1000
    UNION
    SELECT x_start FROM day_06.instructions
    UNION
    SELECT x_end + 1 FROM day_06.instructions
),
-- Turn adjacent x-boundaries into inclusive intervals covering the grid.
x_segments AS (
    SELECT
        row_number() OVER (ORDER BY coordinate) AS segment_id,
        coordinate AS segment_start,
        lead(coordinate) OVER (ORDER BY coordinate) - 1 AS segment_end
    FROM x_boundaries
),
-- Collect the y-boundaries needed to partition the grid.
y_boundaries AS (
    SELECT 0 AS coordinate
    UNION
    SELECT 1000
    UNION
    SELECT y_start FROM day_06.instructions
    UNION
    SELECT y_end + 1 FROM day_06.instructions
),
-- Turn adjacent y-boundaries into inclusive intervals covering the grid.
y_segments AS (
    SELECT
        row_number() OVER (ORDER BY coordinate) AS segment_id,
        coordinate AS segment_start,
        lead(coordinate) OVER (ORDER BY coordinate) - 1 AS segment_end
    FROM y_boundaries
),
-- Each region is a rectangle whose lights all receive exactly the same commands.
grid_regions AS (
    SELECT
        x.segment_id AS x_segment,
        y.segment_id AS y_segment,
        (x.segment_end - x.segment_start + 1)::bigint
            * (y.segment_end - y.segment_start + 1)::bigint AS light_count
    FROM x_segments AS x
    CROSS JOIN y_segments AS y
    WHERE x.segment_end IS NOT NULL
      AND y.segment_end IS NOT NULL
),
-- Pair each instruction only with the regions wholly inside its rectangle.
region_commands AS (
    SELECT
        x.segment_id AS x_segment,
        y.segment_id AS y_segment,
        instruction.instruction_no,
        CASE instruction.action
            WHEN 'turn on' THEN 1
            WHEN 'toggle' THEN 2
            ELSE -1
        END AS brightness_change
    FROM day_06.instructions AS instruction
    JOIN x_segments AS x
      ON x.segment_start BETWEEN instruction.x_start AND instruction.x_end
    JOIN y_segments AS y
      ON y.segment_start BETWEEN instruction.y_start AND instruction.y_end
),
-- Track cumulative brightness changes in instruction order for every region.
cumulative_changes AS (
    SELECT
        x_segment,
        y_segment,
        instruction_no,
        sum(brightness_change) OVER (
            PARTITION BY x_segment, y_segment
            ORDER BY instruction_no
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_change
    FROM region_commands
),
-- Brightness is the total change minus any negative minimum prefix, which accounts
-- for turn-off commands being clamped at zero at every step.
region_brightness AS (
    SELECT
        x_segment,
        y_segment,
        sum(brightness_change) AS total_change,
        min(cumulative_change) AS minimum_prefix
    FROM region_commands
    JOIN cumulative_changes USING (x_segment, y_segment, instruction_no)
    GROUP BY x_segment, y_segment
),
-- Convert each region's ordered changes into its final non-negative brightness.
final_region_brightness AS (
    SELECT
        x_segment,
        y_segment,
        total_change - least(0::bigint, minimum_prefix) AS brightness
    FROM region_brightness
)
-- Weight region brightness by its number of individual lights.
SELECT coalesce(sum(grid_regions.light_count * final_region_brightness.brightness), 0)
    AS total_brightness
FROM grid_regions
LEFT JOIN final_region_brightness USING (x_segment, y_segment);
