-- Day 13, Part 2: include yourself with neutral happiness toward every guest.
WITH RECURSIVE
-- Add the neutral guest in both directions without changing parsed input values.
happiness AS (
    SELECT guest, neighbor, change
    FROM day_13.happiness

    UNION ALL

    SELECT 'Me', guest, 0
    FROM day_13.happiness
    GROUP BY guest

    UNION ALL

    SELECT guest, 'Me', 0
    FROM day_13.happiness
    GROUP BY guest
),
-- List all guests plus yourself; fix the first name to avoid rotational duplicates.
guests AS (
    SELECT DISTINCT guest AS name
    FROM happiness
),
-- The total number of guests determines when a partial seating is complete.
guest_count AS (
    SELECT count(*) AS total
    FROM guests
),
-- Build seatings recursively, summing both guests' contribution for every edge.
seatings(last_guest, seated, happiness) AS (
    SELECT
        (SELECT min(name) FROM guests),
        ARRAY[(SELECT min(name) FROM guests)]::text[],
        0::bigint

    UNION ALL

    SELECT
        next_guest.name,
        seating.seated || next_guest.name,
        seating.happiness + edge_happiness.change
    FROM seatings AS seating
    JOIN guests AS next_guest
        ON next_guest.name <> ALL (seating.seated)
    -- LATERAL computes the two directional contributions for this proposed edge.
    CROSS JOIN LATERAL (
        SELECT current_guest.change + next_guest_change.change AS change
        FROM happiness AS current_guest
        JOIN happiness AS next_guest_change
            ON next_guest_change.guest = next_guest.name
           AND next_guest_change.neighbor = seating.last_guest
        WHERE current_guest.guest = seating.last_guest
          AND current_guest.neighbor = next_guest.name
    ) AS edge_happiness
    -- CROSS JOIN the single-row count to make the recursion's stopping bound explicit.
    CROSS JOIN guest_count
    WHERE cardinality(seating.seated) < guest_count.total
),
-- Complete each circle by adding the final edge back to its first guest.
complete_seatings AS (
    SELECT
        seating.happiness + closing_edge.change AS total_happiness
    FROM seatings AS seating
    CROSS JOIN guest_count
    -- LATERAL calculates the two contributions across the circular closing edge.
    CROSS JOIN LATERAL (
        SELECT last_guest.change + first_guest.change AS change
        FROM happiness AS last_guest
        JOIN happiness AS first_guest
            ON first_guest.guest = seating.seated[1]
           AND first_guest.neighbor = seating.last_guest
        WHERE last_guest.guest = seating.last_guest
          AND last_guest.neighbor = seating.seated[1]
    ) AS closing_edge
    WHERE cardinality(seating.seated) = guest_count.total
)
SELECT max(total_happiness) AS maximum_happiness
FROM complete_seatings;
