-- Day 3, Part 2: count squares with sides in any direction.
WITH candidate_sides AS (
    -- Each unordered pair of trees can be one side of a square; keep the
    -- coordinate order consistent so each side is considered only once.
    SELECT
        first_tree.row_no AS row_no,
        first_tree.col_no AS col_no,
        second_tree.row_no - first_tree.row_no AS delta_row,
        second_tree.col_no - first_tree.col_no AS delta_col
    FROM day_03.trees AS first_tree
    JOIN day_03.trees AS second_tree
        ON (first_tree.row_no, first_tree.col_no)
         < (second_tree.row_no, second_tree.col_no)
),
oriented_sides AS (
    -- A 90-degree rotation gives the perpendicular offset. Both signs check
    -- for a square on either side of the candidate edge.
    SELECT
        candidate_sides.row_no,
        candidate_sides.col_no,
        candidate_sides.delta_row,
        candidate_sides.delta_col,
        offsets.perpendicular_row,
        offsets.perpendicular_col
    FROM candidate_sides
    CROSS JOIN LATERAL (
        VALUES
            (-candidate_sides.delta_col, candidate_sides.delta_row),
            (candidate_sides.delta_col, -candidate_sides.delta_row)
    ) AS offsets (perpendicular_row, perpendicular_col)
),
complete_squares AS (
    -- The endpoints plus both translated endpoints are all four corners.
    SELECT
        oriented_sides.row_no,
        oriented_sides.col_no,
        oriented_sides.delta_row,
        oriented_sides.delta_col,
        oriented_sides.perpendicular_row,
        oriented_sides.perpendicular_col
    FROM oriented_sides
    JOIN day_03.trees AS third_corner
        ON third_corner.row_no =
            oriented_sides.row_no + oriented_sides.perpendicular_row
        AND third_corner.col_no =
            oriented_sides.col_no + oriented_sides.perpendicular_col
    JOIN day_03.trees AS fourth_corner
        ON fourth_corner.row_no =
            oriented_sides.row_no + oriented_sides.delta_row
                + oriented_sides.perpendicular_row
        AND fourth_corner.col_no =
            oriented_sides.col_no + oriented_sides.delta_col
                + oriented_sides.perpendicular_col
)
-- Each square has four sides, so it was found four times above.
SELECT COUNT(*) / 4 AS square_count
FROM complete_squares;
