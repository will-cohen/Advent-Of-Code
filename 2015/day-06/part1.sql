-- Day 6, Part 1: count the lights that are on after applying every instruction.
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
        instruction.action
    FROM day_06.instructions AS instruction
    JOIN x_segments AS x
      ON x.segment_start BETWEEN instruction.x_start AND instruction.x_end
    JOIN y_segments AS y
      ON y.segment_start BETWEEN instruction.y_start AND instruction.y_end
),
-- The final non-toggle command establishes the state before any later toggles.
region_last_set AS (
    SELECT
        x_segment,
        y_segment,
        max(instruction_no) FILTER (WHERE action <> 'toggle') AS last_set_no
    FROM region_commands
    GROUP BY x_segment, y_segment
),
-- Count only toggles after that command; if there is no set command, all toggles count.
region_toggle_counts AS (
    SELECT
        last_set.x_segment,
        last_set.y_segment,
        last_set.last_set_no,
        instruction.action AS last_set_action,
        count(toggle.instruction_no) AS later_toggles
    FROM region_last_set AS last_set
    LEFT JOIN day_06.instructions AS instruction
      ON instruction.instruction_no = last_set.last_set_no
    LEFT JOIN region_commands AS toggle
      ON toggle.x_segment = last_set.x_segment
     AND toggle.y_segment = last_set.y_segment
     AND toggle.action = 'toggle'
     AND toggle.instruction_no > coalesce(last_set.last_set_no, 0)
    GROUP BY
        last_set.x_segment,
        last_set.y_segment,
        last_set.last_set_no,
        instruction.action
),
-- A region is lit if its last set command turned it on and the following toggles are even,
-- or if it was turned off and the following toggles are odd.
lit_regions AS (
    SELECT
        x_segment,
        y_segment,
        CASE
            WHEN last_set_no IS NULL THEN later_toggles % 2 = 1
            WHEN last_set_action = 'turn on' THEN later_toggles % 2 = 0
            ELSE later_toggles % 2 = 1
        END AS is_lit
    FROM region_toggle_counts
)
-- Weight each region's final state by the number of individual lights it contains.
SELECT coalesce(sum(grid_regions.light_count) FILTER (WHERE lit_regions.is_lit), 0)
    AS lights_on
FROM grid_regions
LEFT JOIN lit_regions USING (x_segment, y_segment);
