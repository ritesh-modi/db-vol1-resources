-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.11 - Range join enabled via hint. The hint names the bucket size.
--
  

-- Range join enabled via hint. The hint names the bucket size.
-- Hints must appear immediately after SELECT (Databricks SQL grammar);
-- placing /*+ HINT */ inside an ON clause is a parse error.
SELECT /*+ RANGE_JOIN(s, 3600) */    -- 3600-second (1 hour) bucket
    o.order_id, s.session_id
FROM main_prod.retail.gold_orders   o
JOIN main_prod.retail.gold_sessions s
  ON o.order_ts BETWEEN s.session_start AND s.session_end
WHERE o.order_date = CURRENT_DATE();
