-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.9 - Two-step aggregation with salting for the retail skew example.
--
  

-- Two-step aggregation with salting for the retail skew example.

-- Step 1: salt, aggregate per-salt.
WITH salted AS (
    SELECT
        region_id,
        -- 16-way salt for hot keys; benign for cold keys
        CAST(RAND() * 16 AS INT) AS salt,
        total_amount
    FROM main_prod.retail.gold_orders
)
SELECT region_id, SUM(partial_sum) AS revenue    -- step 2: aggregate per region
FROM (
    SELECT region_id, salt, SUM(total_amount) AS partial_sum  -- step 1
    FROM salted
    GROUP BY region_id, salt                      -- 16x more partitions
)
GROUP BY region_id;

-- Before: 14 minutes (one task handles the NULL region's 120M rows).
-- After:  85 seconds (16 tasks each handle ~7.5M rows).
