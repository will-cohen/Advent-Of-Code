-- Day 3, Part 1: count every grid-aligned square whose four corners are trees.
WITH top_edges AS (
    -- Each pair of trees on one row can be the top edge of a square; its
    -- horizontal distance is the side length.
    SELECT
        top_left.row_no,
        top_left.col_no,
        top_right.col_no - top_left.col_no AS side_length
    FROM day_03.trees AS top_left
    JOIN day_03.trees AS top_right
        ON top_right.row_no = top_left.row_no
        AND top_right.col_no > top_left.col_no
),
complete_squares AS (
    -- A top edge forms exactly one square for each side length whose two
    -- bottom corners also contain trees.
    SELECT
        top_edges.row_no,
        top_edges.col_no,
        top_edges.side_length
    FROM top_edges
    JOIN day_03.trees AS bottom_left
        ON bottom_left.row_no = top_edges.row_no + top_edges.side_length
        AND bottom_left.col_no = top_edges.col_no
    JOIN day_03.trees AS bottom_right
        ON bottom_right.row_no = top_edges.row_no + top_edges.side_length
        AND bottom_right.col_no = top_edges.col_no + top_edges.side_length
)
SELECT COUNT(*) AS square_count
FROM complete_squares;
