-- Day 24: It Hangs in the Balance
-- Safe to rerun: drops and recreates the day_24 schema.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-24/' :data '.dat'

DROP SCHEMA IF EXISTS day_24 CASCADE;
CREATE SCHEMA day_24;

-- Each line is a distinct package, even when two packages have equal weight.
CREATE TABLE day_24.packages (
    package_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    weight     integer NOT NULL CHECK (weight > 0)
);

COPY day_24.packages (weight) FROM :'input_path';

-- Enumerate target-weight groups containing the heaviest remaining package.
-- Requiring that package avoids searching equivalent permutations of the
-- equal-weight groups when testing whether a remainder can be partitioned.
CREATE FUNCTION day_24.target_groups(
    p_remaining_ids integer[],
    p_target bigint
)
RETURNS TABLE(package_ids integer[])
LANGUAGE sql
STABLE
AS $function$
    WITH RECURSIVE
    -- Sort the remaining packages by descending weight to find useful groups
    -- early. The window sum gives the weight still available at each position.
    ordered_packages AS (
        SELECT
            package_id,
            weight::bigint AS weight,
            row_number() OVER (ORDER BY weight DESC, package_id)::integer AS position,
            count(*) OVER ()::integer AS package_count,
            (sum(weight) OVER (
                ORDER BY weight DESC, package_id
                ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING
            ))::bigint AS suffix_weight
        FROM day_24.packages
        WHERE package_id = ANY (p_remaining_ids)
    ),
    -- Build each candidate subset incrementally, retaining only sums that can
    -- still reach the target with the packages left at later positions.
    group_search(position, weight_sum, package_ids) AS (
        SELECT
            2,
            ordered_packages.weight,
            ARRAY[ordered_packages.package_id]
        FROM ordered_packages
        WHERE ordered_packages.position = 1
          AND ordered_packages.weight <= p_target

        UNION ALL

        SELECT
            next_package.position + 1,
            group_search.weight_sum + next_package.weight,
            group_search.package_ids || next_package.package_id
        FROM group_search
        JOIN ordered_packages AS next_package
          ON next_package.position >= group_search.position
        WHERE group_search.weight_sum + next_package.weight <= p_target
          AND group_search.weight_sum + next_package.suffix_weight >= p_target
    )
    SELECT group_search.package_ids
    FROM group_search
    WHERE group_search.weight_sum = p_target
$function$;

-- Test whether the remaining distinct packages split into the requested
-- number of equal-weight groups. The final group is implied by total weight.
CREATE FUNCTION day_24.can_partition(
    p_remaining_ids integer[],
    p_target bigint,
    p_groups_left integer
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
AS $function$
DECLARE
    remaining_weight bigint;
    group_ids integer[];
BEGIN
    SELECT COALESCE(sum(weight), 0)::bigint
    INTO remaining_weight
    FROM day_24.packages
    WHERE package_id = ANY (p_remaining_ids);

    IF p_groups_left = 1 THEN
        RETURN remaining_weight = p_target;
    END IF;

    IF remaining_weight <> p_target * p_groups_left THEN
        RETURN false;
    END IF;

    -- With two groups, any target-weight subset leaves exactly one target-
    -- weight remainder. For more groups, recurse over each possible next group.
    IF p_groups_left = 2 THEN
        RETURN EXISTS (
            SELECT 1
            FROM day_24.target_groups(p_remaining_ids, p_target)
        );
    END IF;

    FOR group_ids IN
        SELECT package_ids
        FROM day_24.target_groups(p_remaining_ids, p_target)
    LOOP
        IF day_24.can_partition(
            ARRAY(
                SELECT remaining.package_id
                FROM unnest(p_remaining_ids) AS remaining(package_id)
                WHERE remaining.package_id <> ALL (group_ids)
            ),
            p_target,
            p_groups_left - 1
        ) THEN
            RETURN true;
        END IF;
    END LOOP;

    RETURN false;
END
$function$;
