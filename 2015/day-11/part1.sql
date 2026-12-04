-- Day 11, Part 1: find the first valid password after the input password.
WITH RECURSIVE
-- Increment one candidate at a time and stop extending once a valid one is found.
password_candidates(password) AS (
    SELECT raw.password
    FROM day_11.raw AS raw

    UNION ALL

    SELECT day_11.increment_password(password_candidates.password)
    FROM password_candidates
    WHERE NOT day_11.password_is_valid(password_candidates.password)
),
-- The first qualifying row is the next password in counting order.
next_password AS (
    SELECT password
    FROM password_candidates
    WHERE day_11.password_is_valid(password)
    LIMIT 1
)
SELECT password
FROM next_password;
