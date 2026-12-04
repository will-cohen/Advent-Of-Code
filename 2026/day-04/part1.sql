-- Day 4, Part 1: sum the shortest repeating instruction sequence for each barcode.
WITH barcode_periods AS (
    -- Generate every possible instruction length from 1 through the barcode
    -- length; LATERAL uses each barcode's own length.
    SELECT
        barcodes.line_no,
        barcodes.barcode,
        periods.instruction_count
    FROM day_04.barcodes AS barcodes
    CROSS JOIN LATERAL generate_series(1, char_length(barcodes.barcode)) AS periods(instruction_count)
),
period_residue_colors AS (
    -- Pair each candidate period with every barcode position (a cross join).
    -- Positions with the same residue use the same printer instruction, so
    -- count the distinct known colors required at each instruction position.
    SELECT
        barcode_periods.line_no,
        barcode_periods.instruction_count,
        (positions.position - 1) % barcode_periods.instruction_count AS instruction_position,
        COUNT(DISTINCT substr(barcode_periods.barcode, positions.position, 1))
            FILTER (WHERE substr(barcode_periods.barcode, positions.position, 1) <> '?')
            AS known_color_count
    FROM barcode_periods
    CROSS JOIN LATERAL generate_series(
        1,
        char_length(barcode_periods.barcode)
    ) AS positions(position)
    GROUP BY
        barcode_periods.line_no,
        barcode_periods.instruction_count,
        instruction_position
),
consistent_periods AS (
    -- A period works only when no instruction position is forced to print
    -- more than one known color; unknown barcode colors impose no constraint.
    SELECT
        period_residue_colors.line_no,
        period_residue_colors.instruction_count
    FROM period_residue_colors
    GROUP BY
        period_residue_colors.line_no,
        period_residue_colors.instruction_count
    HAVING bool_and(period_residue_colors.known_color_count <= 1)
),
minimum_instruction_counts AS (
    -- Select the shortest valid period independently for each barcode.
    SELECT
        consistent_periods.line_no,
        MIN(consistent_periods.instruction_count) AS instruction_count
    FROM consistent_periods
    GROUP BY consistent_periods.line_no
)
SELECT SUM(minimum_instruction_counts.instruction_count) AS answer
FROM minimum_instruction_counts;
