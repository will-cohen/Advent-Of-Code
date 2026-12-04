-- Day 24, Part 1: split the packages into three equal-weight groups.
-- Try first-group sizes from smallest to largest, and within a size examine
-- quantum entanglement in ascending order. The first partitionable candidate
-- therefore has both the fewest packages and the smallest valid QE.
DROP TABLE IF EXISTS day_24_answer;
CREATE TEMP TABLE day_24_answer (quantum_entanglement numeric);

DO $block$
DECLARE
    total_weight bigint;
    package_count integer;
    target_weight bigint;
    group_size integer;
    candidate record;
    remaining_ids integer[];
    found_answer boolean := false;
BEGIN
    SELECT COALESCE(sum(weight), 0)::bigint, count(*)::integer
    INTO total_weight, package_count
    FROM day_24.packages;

    IF total_weight % 3 = 0 THEN
        target_weight := total_weight / 3;

        FOR group_size IN 1..package_count LOOP
            FOR candidate IN
                WITH RECURSIVE
                -- Establish a stable high-to-low package order and compute
                -- suffix weights with a window function for search pruning.
                package_order AS (
                    SELECT
                        package_id,
                        weight::bigint AS weight,
                        row_number() OVER (
                            ORDER BY weight DESC, package_id
                        )::integer AS position,
                        count(*) OVER ()::integer AS package_count,
                        (sum(weight) OVER (
                            ORDER BY weight DESC, package_id
                            ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING
                        ))::bigint AS suffix_weight
                    FROM day_24.packages
                ),
                -- This recursive CTE enumerates distinct package combinations
                -- up to the current size while pruning sums that cannot reach
                -- the required first-group weight.
                first_groups(position, package_total, weight_sum, qe, package_ids) AS (
                    SELECT 1, 0, 0::bigint, 1::numeric, ARRAY[]::integer[]

                    UNION ALL

                    SELECT
                        next_package.position + 1,
                        first_groups.package_total + 1,
                        first_groups.weight_sum + next_package.weight,
                        first_groups.qe * next_package.weight,
                        first_groups.package_ids || next_package.package_id
                    FROM first_groups
                    JOIN package_order AS next_package
                      ON next_package.position >= first_groups.position
                    WHERE first_groups.package_total < group_size
                      AND first_groups.weight_sum + next_package.weight <= target_weight
                      AND next_package.position + group_size
                          - first_groups.package_total - 1 <= next_package.package_count
                      AND first_groups.weight_sum + next_package.suffix_weight
                          >= target_weight
                )
                SELECT package_ids, qe
                FROM first_groups
                WHERE package_total = group_size
                  AND weight_sum = target_weight
                ORDER BY qe, package_ids
            LOOP
                SELECT array_agg(package_id ORDER BY weight DESC, package_id)
                INTO remaining_ids
                FROM day_24.packages
                WHERE package_id <> ALL (candidate.package_ids);

                IF day_24.can_partition(remaining_ids, target_weight, 2) THEN
                    INSERT INTO day_24_answer VALUES (candidate.qe);
                    found_answer := true;
                    EXIT;
                END IF;
            END LOOP;

            EXIT WHEN found_answer;
        END LOOP;
    END IF;
END
$block$;

SELECT quantum_entanglement
FROM day_24_answer;
