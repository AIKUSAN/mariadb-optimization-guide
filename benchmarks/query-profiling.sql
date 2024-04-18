-- Query Profiling and Performance Analysis
-- Run these queries to find performance bottlenecks

-- ===== Enable Slow Query Log =====
SET GLOBAL slow_query_log = 1;
SET GLOBAL long_query_time = 1;  -- Log queries taking > 1 second
SET GLOBAL log_queries_not_using_indexes = 1;

-- ===== Top 20 Slowest Queries =====
SELECT 
    DIGEST_TEXT as query_pattern,
    COUNT_STAR as executions,
    ROUND(AVG_TIMER_WAIT / 1000000000000, 2) as avg_seconds,
    ROUND(MAX_TIMER_WAIT / 1000000000000, 2) as max_seconds,
    ROUND(SUM_ROWS_EXAMINED / COUNT_STAR, 0) as avg_rows_examined,
    ROUND(SUM_ROWS_SENT / COUNT_STAR, 0) as avg_rows_sent
FROM performance_schema.events_statements_summary_by_digest
WHERE DIGEST_TEXT IS NOT NULL
  AND SCHEMA_NAME NOT IN ('performance_schema', 'information_schema', 'mysql')
ORDER BY AVG_TIMER_WAIT DESC
LIMIT 20;

-- ===== Queries with Full Table Scans =====
SELECT 
    DIGEST_TEXT as query_pattern,
    COUNT_STAR as executions,
    SUM_NO_INDEX_USED as full_scans,
    SUM_NO_GOOD_INDEX_USED as no_good_index,
    ROUND(AVG_TIMER_WAIT / 1000000000000, 2) as avg_seconds
FROM performance_schema.events_statements_summary_by_digest
WHERE SUM_NO_INDEX_USED > 0
  OR SUM_NO_GOOD_INDEX_USED > 0
ORDER BY SUM_NO_INDEX_USED DESC, COUNT_STAR DESC
LIMIT 20;

-- ===== Tables with Most Full Scans =====
SELECT 
    OBJECT_SCHEMA as database_name,
    OBJECT_NAME as table_name,
    COUNT_STAR as total_queries,
    COUNT_READ as full_table_scans,
    COUNT_FETCH as rows_fetched
FROM performance_schema.table_io_waits_summary_by_table
WHERE OBJECT_SCHEMA NOT IN ('performance_schema', 'information_schema', 'mysql')
  AND COUNT_READ > 1000
ORDER BY COUNT_READ DESC
LIMIT 20;

-- ===== InnoDB Buffer Pool Hit Ratio =====
-- Should be > 99% for good performance
SELECT 
    ROUND((1 - (Innodb_buffer_pool_reads / Innodb_buffer_pool_read_requests)) * 100, 2) as hit_ratio_pct,
    Innodb_buffer_pool_read_requests as total_requests,
    Innodb_buffer_pool_reads as disk_reads
FROM (
    SELECT 
        VARIABLE_VALUE as Innodb_buffer_pool_read_requests
    FROM information_schema.GLOBAL_STATUS
    WHERE VARIABLE_NAME = 'Innodb_buffer_pool_read_requests'
) as requests
JOIN (
    SELECT 
        VARIABLE_VALUE as Innodb_buffer_pool_reads
    FROM information_schema.GLOBAL_STATUS
    WHERE VARIABLE_NAME = 'Innodb_buffer_pool_reads'
) as reads;

-- ===== Connection Statistics =====
SELECT 
    SUBSTRING_INDEX(HOST, ':', 1) as client_host,
    COUNT(*) as connections,
    SUM(IF(COMMAND = 'Sleep', 1, 0)) as sleeping,
    SUM(IF(COMMAND != 'Sleep', 1, 0)) as active
FROM information_schema.PROCESSLIST
GROUP BY SUBSTRING_INDEX(HOST, ':', 1)
ORDER BY connections DESC;

-- ===== Temporary Table Usage =====
SELECT 
    DIGEST_TEXT as query_pattern,
    COUNT_STAR as executions,
    SUM_CREATED_TMP_TABLES as tmp_tables_created,
    SUM_CREATED_TMP_DISK_TABLES as tmp_disk_tables,
    ROUND((SUM_CREATED_TMP_DISK_TABLES / SUM_CREATED_TMP_TABLES) * 100, 2) as pct_disk_tmp_tables
FROM performance_schema.events_statements_summary_by_digest
WHERE SUM_CREATED_TMP_TABLES > 0
ORDER BY SUM_CREATED_TMP_DISK_TABLES DESC
LIMIT 20;

-- ===== Table Lock Waits =====
SELECT 
    OBJECT_SCHEMA as database_name,
    OBJECT_NAME as table_name,
    COUNT_STAR as total_locks,
    SUM_TIMER_WAIT / 1000000000000 as total_wait_seconds,
    ROUND(AVG_TIMER_WAIT / 1000000000000, 4) as avg_wait_seconds
FROM performance_schema.table_lock_waits_summary_by_table
WHERE OBJECT_SCHEMA NOT IN ('performance_schema', 'information_schema', 'mysql')
  AND COUNT_STAR > 0
ORDER BY SUM_TIMER_WAIT DESC
LIMIT 20;

-- ===== Reset Statistics =====
-- Uncomment to reset performance_schema counters
-- TRUNCATE TABLE performance_schema.events_statements_summary_by_digest;
-- TRUNCATE TABLE performance_schema.table_io_waits_summary_by_table;
-- TRUNCATE TABLE performance_schema.table_lock_waits_summary_by_table;

-- ===== Profile a Specific Query =====
-- Run your slow query with profiling enabled:
-- SET profiling = 1;
-- SELECT ... your query ...;
-- SHOW PROFILES;
-- SHOW PROFILE FOR QUERY 1;  -- Replace 1 with query ID from SHOW PROFILES
