-- Day 18, Part 1: simulate the ordinary light rules for the configured number of steps.
WITH RECURSIVE
-- Gather dimensions and the number of iterations for this input.
settings AS (
    SELECT width, height, part1_steps AS steps
    FROM day_18.configuration
),
-- Represent the full grid as an ordered array of text rows.
initial_grid AS (
    SELECT array_agg(raw.line ORDER BY raw.row_no) AS rows
    FROM day_18.raw AS raw
),
-- Each recursive iteration builds a complete next grid from the previous generation.
generations (generation, rows) AS (
    SELECT 0, initial_grid.rows
    FROM initial_grid

    UNION ALL

    SELECT
        generations.generation + 1,
        ARRAY(
            SELECT next_row.line
            FROM generate_series(1, settings.height) AS row_position(row_no)
            -- LATERAL builds each next row using its row number and the current generation.
            CROSS JOIN LATERAL (
                SELECT string_agg(
                    CASE
                        WHEN neighbors.on_count = 3
                          OR (
                              substring(
                                  generations.rows[row_position.row_no]
                                  FROM column_position.column_no FOR 1
                              ) = '#'
                              AND neighbors.on_count = 2
                          )
                        THEN '#'
                        ELSE '.'
                    END,
                    '' ORDER BY column_position.column_no
                ) AS line
                FROM generate_series(1, settings.width) AS column_position(column_no)
                -- LATERAL counts neighbors relative to this cell in the current generation.
                CROSS JOIN LATERAL (
                    SELECT count(*) FILTER (
                        WHERE substring(
                            generations.rows[row_position.row_no + row_offset.row_delta]
                            FROM column_position.column_no + column_offset.column_delta FOR 1
                        ) = '#'
                    ) AS on_count
                    FROM generate_series(-1, 1) AS row_offset(row_delta)
                    -- CROSS JOIN forms every row/column offset pair around the current cell.
                    CROSS JOIN generate_series(-1, 1) AS column_offset(column_delta)
                    WHERE (row_offset.row_delta <> 0 OR column_offset.column_delta <> 0)
                      AND row_position.row_no + row_offset.row_delta BETWEEN 1 AND settings.height
                      AND column_position.column_no + column_offset.column_delta BETWEEN 1 AND settings.width
                ) AS neighbors
            ) AS next_row
            ORDER BY row_position.row_no
        )
    FROM generations
    -- CROSS JOIN adds the single row of dimensions and step-count settings to each generation.
    CROSS JOIN settings
    WHERE generations.generation < settings.steps
),
-- Select the fully simulated grid at the requested final generation.
final_grid AS (
    SELECT generations.rows
    FROM generations
    CROSS JOIN settings
    WHERE generations.generation = settings.steps
),
-- Count lit cells by subtracting each row's non-lit characters from its width.
lit_counts AS (
    SELECT length(line) - length(replace(line, '#', '')) AS lights_on
    FROM final_grid
    -- LATERAL expands the final array into one row per grid row.
    CROSS JOIN LATERAL unnest(final_grid.rows) AS grid_line(line)
)
-- Sum row counts to report the final number of illuminated lights.
SELECT coalesce(sum(lights_on), 0) AS lights_on
FROM lit_counts;
