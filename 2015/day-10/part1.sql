-- Day 10, Part 1: find the length after 40 look-and-say iterations.
WITH RECURSIVE
-- Each row contains the sequence after the numbered iteration; recursion stops at 40.
sequence_steps(iteration, sequence) AS (
    SELECT 0, raw.sequence
    FROM day_10.raw AS raw

    UNION ALL

    SELECT
        sequence_steps.iteration + 1,
        day_10.next_sequence(sequence_steps.sequence)
    FROM sequence_steps
    WHERE sequence_steps.iteration < 40
)
SELECT
    iteration,
    length(sequence) AS result_length
FROM sequence_steps
WHERE iteration = 40;
