-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.1 - Same query, four lenses.
--
  

-- Same query, four lenses.

-- 1. EXPLAIN: physical plan only. Use when you want "what will actually run."
EXPLAIN
SELECT r.region_name, SUM(o.total_amount) AS revenue
FROM main_prod.retail.gold_orders    o
JOIN main_prod.retail.dim_region     r ON o.region_id = r.region_id
WHERE o.order_date >= DATE '2026-01-01'
GROUP BY r.region_name;

-- 2. EXPLAIN FORMATTED: physical plan, tree-formatted, readable. Default choice.
EXPLAIN FORMATTED
SELECT r.region_name, SUM(o.total_amount) AS revenue
FROM main_prod.retail.gold_orders    o
JOIN main_prod.retail.dim_region     r ON o.region_id = r.region_id
WHERE o.order_date >= DATE '2026-01-01'
GROUP BY r.region_name;

-- 3. EXPLAIN EXTENDED: parsed + analyzed + optimized + physical, in one dump.
--    Use when the physical plan is surprising and you want to see how
--    Catalyst transformed your query.
EXPLAIN EXTENDED
SELECT r.region_name, SUM(o.total_amount) AS revenue
FROM main_prod.retail.gold_orders    o
JOIN main_prod.retail.dim_region     r ON o.region_id = r.region_id
WHERE o.order_date >= DATE '2026-01-01'
GROUP BY r.region_name;

-- 4. EXPLAIN COST: physical plan annotated with row-count and byte estimates.
--    Use when join order is wrong: the optimizer's size estimates are usually
--    where the bad decision came from.
EXPLAIN COST
SELECT r.region_name, SUM(o.total_amount) AS revenue
FROM main_prod.retail.gold_orders    o
JOIN main_prod.retail.dim_region     r ON o.region_id = r.region_id
WHERE o.order_date >= DATE '2026-01-01'
GROUP BY r.region_name;
