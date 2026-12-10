-- Day 8, Part 1: generate the password.
--
-- Step N appends, in reverse, the N letters that start at the Nth letter.
-- Keep extending the string until it reaches the password's last letter,
-- then read the password out of it.
WITH RECURSIVE extension(step_no, letters) AS (
    SELECT 0, seed
    FROM day_08.params

    UNION ALL

    SELECT
        extension.step_no + 1,
        extension.letters
            || reverse(substr(extension.letters, extension.step_no + 1, extension.step_no + 1))
    FROM extension
    CROSS JOIN day_08.params AS params
    WHERE length(extension.letters) < params.password_start + params.password_length - 1
)
SELECT substr(extension.letters, params.password_start::integer, params.password_length) AS password
FROM extension
CROSS JOIN day_08.params AS params
ORDER BY extension.step_no DESC
LIMIT 1;
