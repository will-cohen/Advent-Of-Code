-- Day 12, Part 1: count regions that can hold all requested presents.
WITH RECURSIVE
-- Count occupied cells in each shape to get a necessary area bound.
shape_areas AS (
    SELECT
        shape_cells.shape_no,
        COUNT(*) FILTER (WHERE shape_cells.is_filled)::integer AS area
    FROM day_12.shape_cells AS shape_cells
    GROUP BY shape_cells.shape_no
),
-- Summarize each region's total presents and the area they require.
region_summary AS (
    SELECT
        regions.region_no,
        LEAST(regions.width, regions.height) AS width,
        GREATEST(regions.width, regions.height) AS height,
        COALESCE(SUM(requirements.quantity), 0)::integer AS gift_count,
        COALESCE(SUM(requirements.quantity * shape_areas.area), 0)::integer AS gift_area
    FROM day_12.regions AS regions
    LEFT JOIN day_12.region_requirements AS requirements
        ON requirements.region_no = regions.region_no
    LEFT JOIN shape_areas
        ON shape_areas.shape_no = requirements.shape_no
    GROUP BY regions.region_no, regions.width, regions.height
),
-- Each present fits inside a 3x3 box, so separate 3x3 boxes prove a region fits.
guaranteed_fit AS (
    SELECT region_no
    FROM region_summary
    WHERE gift_count <= (width / 3) * (height / 3)
),
-- Only regions not settled by the simple bounds need exact placement search.
uncertain_regions AS (
    SELECT region_summary.*
    FROM region_summary
    WHERE gift_count > (width / 3) * (height / 3)
      AND gift_area <= width * height
),
-- CROSS JOIN pairs each cell with every reflection and rotation.
transformed_shape_cells AS (
    SELECT
        shape_cells.shape_no,
        flips.flip_x,
        rotations.rotation,
        CASE rotations.rotation
            WHEN 0 THEN CASE WHEN flips.flip_x = 1 THEN -shape_cells.column_no ELSE shape_cells.column_no END
            WHEN 1 THEN -shape_cells.row_no
            WHEN 2 THEN CASE WHEN flips.flip_x = 1 THEN shape_cells.column_no ELSE -shape_cells.column_no END
            ELSE shape_cells.row_no
        END AS transformed_x,
        CASE rotations.rotation
            WHEN 0 THEN shape_cells.row_no
            WHEN 1 THEN CASE WHEN flips.flip_x = 1 THEN -shape_cells.column_no ELSE shape_cells.column_no END
            WHEN 2 THEN -shape_cells.row_no
            ELSE CASE WHEN flips.flip_x = 1 THEN shape_cells.column_no ELSE -shape_cells.column_no END
        END AS transformed_y
    FROM day_12.shape_cells AS shape_cells
    CROSS JOIN generate_series(0, 1) AS flips(flip_x)
    CROSS JOIN generate_series(0, 3) AS rotations(rotation)
    WHERE shape_cells.is_filled
),
-- Window minima preserve individual cells while finding each orientation's
-- origin, allowing it to be shifted back to (0, 0).
normalized_shape_cells AS (
    SELECT
        transformed_shape_cells.shape_no,
        transformed_shape_cells.flip_x,
        transformed_shape_cells.rotation,
        transformed_shape_cells.transformed_x
            - MIN(transformed_shape_cells.transformed_x) OVER (
                PARTITION BY transformed_shape_cells.shape_no,
                    transformed_shape_cells.flip_x,
                    transformed_shape_cells.rotation
            ) AS column_no,
        transformed_shape_cells.transformed_y
            - MIN(transformed_shape_cells.transformed_y) OVER (
                PARTITION BY transformed_shape_cells.shape_no,
                    transformed_shape_cells.flip_x,
                    transformed_shape_cells.rotation
            ) AS row_no
    FROM transformed_shape_cells
),
-- Deduplicate symmetric orientations and retain their cells and dimensions.
shape_orientations AS (
    SELECT DISTINCT ON (shape_no, cell_offsets)
        shape_no,
        cell_offsets,
        shape_width,
        shape_height
    FROM (
        SELECT
            shape_no,
            flip_x,
            rotation,
            array_agg(row_no * 3 + column_no ORDER BY row_no, column_no) AS cell_offsets,
            (MAX(column_no) + 1)::integer AS shape_width,
            (MAX(row_no) + 1)::integer AS shape_height
        FROM normalized_shape_cells
        GROUP BY shape_no, flip_x, rotation
    ) AS orientation_variants
    ORDER BY shape_no, cell_offsets, flip_x, rotation
),
-- This window function numbers orientations independently within each shape.
orientations AS (
    SELECT
        shape_no,
        row_number() OVER (PARTITION BY shape_no ORDER BY cell_offsets) AS orientation_no,
        cell_offsets,
        shape_width,
        shape_height
    FROM shape_orientations
),
-- LATERAL generates positions and cell offsets using each preceding region
-- and orientation. Only unresolved regions need these candidate placements.
placement_cells AS (
    SELECT
        regions.region_no,
        orientations.shape_no,
        orientations.orientation_no,
        positions.left_no,
        positions_y.top_no,
        ((positions_y.top_no + offsets.cell_offset / 3) * regions.width
            + positions.left_no + offsets.cell_offset % 3)::integer AS cell_no
    FROM uncertain_regions AS regions
    JOIN orientations
        ON orientations.shape_width <= regions.width
       AND orientations.shape_height <= regions.height
    CROSS JOIN LATERAL generate_series(
        0,
        regions.width - orientations.shape_width
    ) AS positions(left_no)
    CROSS JOIN LATERAL generate_series(
        0,
        regions.height - orientations.shape_height
    ) AS positions_y(top_no)
    CROSS JOIN LATERAL unnest(orientations.cell_offsets) AS offsets(cell_offset)
),
-- Materialize unique placement masks once, outside the recursive search.
-- Bitwise AND tests collisions without scanning arrays of occupied cells.
placements AS MATERIALIZED (
    SELECT DISTINCT
        placement_cells.region_no,
        placement_cells.shape_no::integer + 1 AS shape_index,
        bit_or(set_bit(
            repeat('0', regions.width * regions.height)::bit varying,
            placement_cells.cell_no,
            1
        )) AS cell_mask
    FROM placement_cells
    JOIN uncertain_regions AS regions
        ON regions.region_no = placement_cells.region_no
    GROUP BY
        placement_cells.region_no,
        placement_cells.shape_no,
        placement_cells.orientation_no,
        placement_cells.left_no,
        placement_cells.top_no,
        regions.width,
        regions.height
),
-- A choice either places a present or leaves one cell unused. The latter is
-- necessary because the region need not be covered completely.
cell_choices AS MATERIALIZED (
    SELECT
        placements.region_no,
        placements.shape_index,
        placements.cell_mask
    FROM placements

    UNION ALL

    SELECT
        regions.region_no,
        NULL::integer,
        set_bit(
            repeat('0', regions.width * regions.height)::bit varying,
            cells.cell_no,
            1
        )
    FROM uncertain_regions AS regions
    CROSS JOIN LATERAL generate_series(
        0, regions.width * regions.height - 1
    ) AS cells(cell_no)
),
-- Solve each region separately so EXISTS stops at its first complete packing.
exact_fit AS (
    SELECT regions.region_no
    FROM uncertain_regions AS regions
    JOIN day_12.regions AS input_regions
        ON input_regions.region_no = regions.region_no
    WHERE EXISTS (
        WITH RECURSIVE
        -- Every step decides the first still-undecided cell: cover it with a
        -- present, or spend one unused cell. UNION merges identical (the mask is kept as text because
        -- bit varying is not hashable, which recursive UNION requires) masks and
        -- remaining inventories reached through different placement orders.
        packing_states(decided_cells, quantities, unused_left) AS (
            SELECT
                repeat('0', regions.width * regions.height)::text,
                input_regions.shape_quantities,
                regions.width * regions.height - regions.gift_area

            UNION

            SELECT
                (states.decided_cells::bit varying | choices.cell_mask)::text,
                CASE WHEN choices.shape_index IS NULL THEN states.quantities
                     ELSE states.quantities[1:choices.shape_index - 1]
                         || (states.quantities[choices.shape_index] - 1)
                         || states.quantities[choices.shape_index + 1:cardinality(states.quantities)]
                END,
                states.unused_left - CASE WHEN choices.shape_index IS NULL THEN 1 ELSE 0 END
            FROM packing_states AS states
            JOIN cell_choices AS choices
                ON choices.region_no = regions.region_no
            WHERE EXISTS (
                  SELECT 1 FROM unnest(states.quantities) AS q(quantity) WHERE quantity > 0
              )
              AND position('0' IN states.decided_cells::text) > 0
              AND get_bit(
                  choices.cell_mask,
                  position('0' IN states.decided_cells::text) - 1
              ) = 1
              AND (states.decided_cells::bit varying & choices.cell_mask)
                  = repeat('0', regions.width * regions.height)::bit varying
              AND (
                  (choices.shape_index IS NULL AND states.unused_left > 0)
                  OR states.quantities[choices.shape_index] > 0
              )
        )
        SELECT 1
        FROM packing_states
        WHERE NOT EXISTS (
            SELECT 1 FROM unnest(quantities) AS q(quantity) WHERE quantity > 0
        )
    )
)
-- Count regions proven by the 3x3 bound or by the exact fallback search.
SELECT COUNT(*) AS answer
FROM (
    SELECT region_no FROM guaranteed_fit
    UNION
    SELECT region_no FROM exact_fit
) AS fitting_regions;
