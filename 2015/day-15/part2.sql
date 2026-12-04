-- Day 15, Part 2: maximize the cookie score while requiring exactly 500 calories.
WITH RECURSIVE
-- Window functions assign a stable position to every ingredient and expose the total count.
ordered_ingredients AS (
    SELECT
        row_number() OVER (ORDER BY ingredient_no)::integer AS ingredient_index,
        count(*) OVER ()::integer AS ingredient_count,
        capacity,
        durability,
        flavor,
        texture,
        calories
    FROM day_15.ingredients
),
-- Each recursive row assigns teaspoons to the next ingredient, carrying running totals.
allocations (
    ingredient_index,
    teaspoons_remaining,
    capacity_total,
    durability_total,
    flavor_total,
    texture_total,
    calories_total
) AS (
    SELECT 0, 100, 0::bigint, 0::bigint, 0::bigint, 0::bigint, 0::bigint

    UNION ALL

    SELECT
        ingredient.ingredient_index,
        allocation.teaspoons_remaining - portion.teaspoons,
        allocation.capacity_total + portion.teaspoons * ingredient.capacity,
        allocation.durability_total + portion.teaspoons * ingredient.durability,
        allocation.flavor_total + portion.teaspoons * ingredient.flavor,
        allocation.texture_total + portion.teaspoons * ingredient.texture,
        allocation.calories_total + portion.teaspoons * ingredient.calories
    FROM allocations AS allocation
    JOIN ordered_ingredients AS ingredient
      ON ingredient.ingredient_index = allocation.ingredient_index + 1
    -- LATERAL generates portions from the remaining amount in this allocation state.
    CROSS JOIN LATERAL generate_series(0, allocation.teaspoons_remaining) AS portion(teaspoons)
    WHERE ingredient.ingredient_index < ingredient.ingredient_count
       OR portion.teaspoons = allocation.teaspoons_remaining
),
-- Keep only complete recipes with 500 calories, then compute the clamped property product.
recipe_scores AS (
    SELECT
        greatest(capacity_total, 0)::numeric
        * greatest(durability_total, 0)
        * greatest(flavor_total, 0)
        * greatest(texture_total, 0) AS score
    FROM allocations
    WHERE ingredient_index = (SELECT max(ingredient_index) FROM ordered_ingredients)
      AND teaspoons_remaining = 0
      AND calories_total = 500
)
-- Return the best qualifying score; NULL means no recipe meets the calorie requirement.
SELECT max(score) AS highest_500_calorie_cookie_score
FROM recipe_scores;
