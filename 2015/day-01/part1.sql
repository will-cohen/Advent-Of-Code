-- Day 1, Part 1: each '(' raises the floor by 1 and each ')' lowers it by 1.
-- Summing the per-instruction changes gives Santa's final floor from 0.
SELECT SUM(floor_change) AS final_floor
FROM day_01.instructions;
