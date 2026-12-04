-- Day 11, Part 2: find the valid password after the one produced in Part 1.
WITH RECURSIVE
-- Search forward from the original password to reproduce the first answer.
first_candidates(password) AS (
    SELECT raw.password
    FROM day_11.raw AS raw

    UNION ALL

    SELECT day_11.increment_password(first_candidates.password)
    FROM first_candidates
    WHERE NOT day_11.password_is_valid(first_candidates.password)
),
-- Retain the first policy-compliant password as the starting point for Part 2.
first_password AS (
    SELECT password
    FROM first_candidates
    WHERE day_11.password_is_valid(password)
    LIMIT 1
),
-- Continue counting from that answer until the following valid password appears.
second_candidates(password) AS (
    SELECT day_11.increment_password(password)
    FROM first_password

    UNION ALL

    SELECT day_11.increment_password(second_candidates.password)
    FROM second_candidates
    WHERE NOT day_11.password_is_valid(second_candidates.password)
),
-- Select the next password in counting order.
second_password AS (
    SELECT password
    FROM second_candidates
    WHERE day_11.password_is_valid(password)
    LIMIT 1
)
SELECT password
FROM second_password;
