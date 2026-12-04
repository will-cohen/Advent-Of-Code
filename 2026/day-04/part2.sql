-- Day 4, Part 2: find the shortest repeating instruction sequence for the
-- input lines concatenated into one barcode.
WITH RECURSIVE combined_barcode AS (
    -- Newlines separate input records but are not part of the barcode.
    -- Store individual characters in an array for constant-time position lookups.
    SELECT string_to_array(
        string_agg(barcodes.barcode, '' ORDER BY barcodes.line_no),
        NULL
    ) AS characters
    FROM day_04.barcodes AS barcodes
),
candidate_periods(instruction_count) AS (
    -- Start with the shortest possible instruction sequence.
    SELECT 1

    UNION ALL

    -- Advance only while the current period has a conflicting pair of known
    -- colors in the same residue. Compare later positions at multiples of the
    -- candidate period; EXISTS stops as soon as one conflict proves it invalid.
    -- The cross join attaches the single concatenated barcode to each candidate.
    SELECT candidate_periods.instruction_count + 1
    FROM candidate_periods
    CROSS JOIN combined_barcode
    WHERE candidate_periods.instruction_count < cardinality(combined_barcode.characters)
      AND EXISTS (
          SELECT 1
          FROM generate_series(
              1,
              cardinality(combined_barcode.characters)
          ) AS earlier_positions(position)
          WHERE combined_barcode.characters[earlier_positions.position] <> '?'
            AND EXISTS (
                SELECT 1
                FROM generate_series(
                    earlier_positions.position + candidate_periods.instruction_count,
                    cardinality(combined_barcode.characters),
                    candidate_periods.instruction_count
                ) AS later_positions(position)
                WHERE combined_barcode.characters[later_positions.position] <> '?'
                  AND combined_barcode.characters[later_positions.position]
                      <> combined_barcode.characters[earlier_positions.position]
            )
      )
)
-- Candidate lengths are tried in increasing order and stop at the first one
-- without a conflict, so the final generated length is the minimum.
SELECT MAX(candidate_periods.instruction_count) AS answer
FROM candidate_periods;
