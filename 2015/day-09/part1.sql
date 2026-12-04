-- Day 9, Part 1: find the shortest route that visits each location once.
WITH RECURSIVE
-- Enumerate each location as a possible starting point.
locations AS (
    SELECT DISTINCT from_city AS city
    FROM day_09.distances
),
-- The route must contain every location before it is considered complete.
location_count AS (
    SELECT count(*) AS total
    FROM locations
),
-- The anchor starts a route at each location; the recursive member appends an
-- unvisited neighbor, stopping once a route has visited every location.
routes (last_city, visited, distance) AS (
    SELECT
        city,
        ARRAY[city]::text[],
        0::bigint
    FROM locations

    UNION ALL

    SELECT
        edge.to_city,
        route.visited || edge.to_city,
        route.distance + edge.distance
    FROM routes AS route
    JOIN day_09.distances AS edge
        ON edge.from_city = route.last_city
    -- Pair each route with the one-row total so recursion stops at full length.
    CROSS JOIN location_count
    WHERE edge.to_city <> ALL (route.visited)
      AND cardinality(route.visited) < location_count.total
),
-- Keep only routes whose path includes all locations.
complete_routes AS (
    SELECT route.visited, route.distance
    FROM routes AS route
    -- Compare each generated route with the shared one-row location total.
    CROSS JOIN location_count
    WHERE cardinality(route.visited) = location_count.total
)
-- Return every route tied for the shortest total distance.
SELECT
    array_to_string(visited, ' -> ') AS route,
    distance
FROM complete_routes
WHERE distance = (SELECT min(distance) FROM complete_routes);
