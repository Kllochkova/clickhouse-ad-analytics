USE ad_analytics;


-- 1. Размеры таблиц и степень фрагментации

SELECT
    table,
    count() AS active_parts,
    uniqExact(partition) AS partitions_count,
    sum(rows) AS total_rows,
    formatReadableSize(sum(bytes_on_disk)) AS disk_size
FROM system.parts
WHERE database = currentDatabase()
  AND active
GROUP BY table
ORDER BY table;


-- 2. Распределение данных по партициям

SELECT
    table,
    partition,
    count() AS parts_count,
    sum(rows) AS total_rows,
    formatReadableSize(sum(bytes_on_disk)) AS disk_size
FROM system.parts
WHERE database = currentDatabase()
  AND active
GROUP BY table, partition
ORDER BY table, partition;


-- 3. Состояние фоновых слияний

SELECT
    database,
    table,
    elapsed,
    round(progress * 100, 2) AS progress_percent,
    num_parts,
    formatReadableSize(total_size_bytes_compressed)
        AS merge_size
FROM system.merges
WHERE database = currentDatabase();


-- 4. Проверка структуры таблиц и политики TTL

SHOW CREATE TABLE raw_ads_events;

SHOW CREATE TABLE campaign_kpi;


-- 5. Отключаем кеш результатов и кеш условий
-- для более прозрачного сравнения планов

SET use_query_cache = 0;

SET use_query_condition_cache = 0;

SET use_skip_indexes_on_data_read = 0;

SET log_queries = 1;


-- 6. План запроса без фильтрации

EXPLAIN indexes = 1
SELECT
    sum(cost),
    sum(revenue)
FROM raw_ads_events;


-- 7. План запроса с фильтрацией по месяцу

EXPLAIN indexes = 1
SELECT
    sum(cost),
    sum(revenue)
FROM raw_ads_events
WHERE event_date >= toStartOfMonth(today() - 1)
  AND event_date < addMonths(toStartOfMonth(today() - 1), 1);


-- 8. План с фильтрацией по кампании и месяцу

EXPLAIN indexes = 1
SELECT
    sum(cost),
    sum(revenue)
FROM raw_ads_events
WHERE campaign_id = 1
  AND event_date >= toStartOfMonth(today() - 1)
  AND event_date < addMonths(toStartOfMonth(today() - 1), 1);


-- 9. Агрегация исходных событий

SELECT
    campaign_id,
    countIf(event_type = 'impression') AS impressions,
    countIf(event_type = 'click') AS clicks,
    countIf(event_type = 'conversion') AS conversions,
    sum(cost) AS spend,
    sum(revenue) AS revenue
FROM raw_ads_events
GROUP BY campaign_id
ORDER BY campaign_id
SETTINGS log_comment = 'ad_optimization_raw';


-- 10. Аналогичный запрос к готовой витрине

SELECT
    campaign_id,
    sum(impressions) AS total_impressions,
    sum(clicks) AS total_clicks,
    sum(conversions) AS total_conversions,
    sum(spend) AS total_spend,
    sum(revenue) AS total_revenue
FROM campaign_kpi
GROUP BY campaign_id
ORDER BY campaign_id
SETTINGS log_comment = 'ad_optimization_kpi';


-- 11. Принудительно сохраняем журнал запросов

SYSTEM FLUSH LOGS;


-- 12. Сравнение фактических характеристик запросов

SELECT
    log_comment,
    query_duration_ms,
    read_rows,
    formatReadableSize(read_bytes) AS read_size,
    formatReadableSize(memory_usage) AS memory
FROM system.query_log
WHERE type = 'QueryFinish'
  AND is_initial_query = 1
  AND current_database = currentDatabase()
  AND log_comment IN (
      'ad_optimization_raw',
      'ad_optimization_kpi'
  )
ORDER BY event_time_microseconds DESC
LIMIT 1 BY log_comment;