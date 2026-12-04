-- Day 10, Part 2: find the length after 50 look-and-say iterations.
WITH RECURSIVE
-- Each row contains the sequence after the numbered iteration; recursion stops at 50.
sequence_steps(iteration, sequence) AS (
    SELECT 0, raw.sequence
    FROM day_10.raw AS raw

    UNION ALL

    SELECT
        sequence_steps.iteration + 1,
        day_10.next_sequence(sequence_steps.sequence)
    FROM sequence_steps
    WHERE sequence_steps.iteration < 50
)
SELECT
    iteration,
    length(sequence) AS result_length
FROM sequence_steps
WHERE iteration = 50;
