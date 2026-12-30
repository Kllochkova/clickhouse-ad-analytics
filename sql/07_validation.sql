USE ad_analytics;

SET join_use_nulls = 1;


-- 1. Проверка справочников

SELECT
    'Channels: count and uniqueness' AS test_name,
    count() >= 4
        AND count() = uniqExact(channel_id) AS test_result
FROM channels

UNION ALL

SELECT
    'Campaigns: count and uniqueness',
    count() >= 4
        AND count() = uniqExact(campaign_id)
FROM campaigns

UNION ALL

SELECT
    'Campaigns: target audiences',
    uniqExact(target_audience) > 1
FROM campaigns;


-- 2. Проверка исходных событий

SELECT
    'RAW: minimum events count' AS test_name,
    count() >= 10000 AS test_result
FROM raw_ads_events

UNION ALL

SELECT
    'RAW: unique event_id',
    count() = uniqExact(event_id)
FROM raw_ads_events

UNION ALL

SELECT
    'RAW: event types',
    uniqExact(event_type) = 3
FROM raw_ads_events

UNION ALL

SELECT
    'RAW: devices and countries',
    uniqExact(device) > 1 AND uniqExact(country) > 1
FROM raw_ads_events

UNION ALL

SELECT
    'RAW: valid financial amounts',
    countIf(
        cost < 0
        OR revenue < 0
        OR (event_type != 'click' AND cost != 0)
        OR (event_type != 'conversion' AND revenue != 0)
    ) = 0
FROM raw_ads_events;


-- 3. Ссылочная целостность

SELECT
    'RAW: campaign and channel references' AS test_name,
    countIf(
        isNull(c.campaign_id)
        OR isNull(ch.channel_id)
        OR r.channel_id != c.channel_id
        OR r.event_date < c.start_date
        OR r.event_date > c.end_date
    ) = 0 AS test_result

FROM raw_ads_events r

LEFT JOIN campaigns c
    ON r.campaign_id = c.campaign_id

LEFT JOIN channels ch
    ON r.channel_id = ch.channel_id;


SELECT
    'Campaigns: channel references' AS test_name,
    countIf(isNull(ch.channel_id)) = 0 AS test_result
FROM campaigns c
LEFT JOIN channels ch
    ON c.channel_id = ch.channel_id;


-- 4. Заполненность и уникальность витрины

SELECT
    'KPI: non-empty table' AS test_name,
    count() > 0 AS test_result
FROM campaign_kpi

UNION ALL

SELECT
    'KPI: unique business key',
    count() = uniqExact(
        tuple(campaign_id, event_date, channel_id)
    )
FROM campaign_kpi;


-- 5. Независимая сверка всех агрегатов

SELECT
    'KPI: raw aggregation reconciliation' AS test_name,

    countIf(
        isNull(e.campaign_id)
        OR isNull(k.campaign_id)
        OR e.impressions != k.impressions
        OR e.clicks != k.clicks
        OR e.conversions != k.conversions
        OR e.spend != k.spend
        OR e.revenue != k.revenue
    ) = 0 AS test_result

FROM (
    SELECT
        campaign_id,
        event_date,
        channel_id,
        countIf(event_type = 'impression') AS impressions,
        countIf(event_type = 'click') AS clicks,
        countIf(event_type = 'conversion') AS conversions,
        sum(cost) AS spend,
        sum(revenue) AS revenue
    FROM raw_ads_events
    GROUP BY
        campaign_id,
        event_date,
        channel_id
) e

FULL OUTER JOIN campaign_kpi k
    ON e.campaign_id = k.campaign_id
    AND e.event_date = k.event_date
    AND e.channel_id = k.channel_id;


-- 6. Проверка логики рекламной воронки

SELECT
    'KPI: valid funnel' AS test_name,
    countIf(
        clicks > impressions
        OR conversions > clicks
        OR spend < 0
        OR revenue < 0
    ) = 0 AS test_result
FROM campaign_kpi;


-- 7. Проверка формул KPI

SELECT
    'KPI: CTR formula' AS test_name,
    countIf(
        ifNull(ctr, -1000000000.0)
        != ifNull(
            round(100.0 * clicks / nullIf(impressions, 0), 4),
            -1000000000.0
        )
    ) = 0 AS test_result
FROM campaign_kpi

UNION ALL

SELECT
    'KPI: CVR formula',
    countIf(
        ifNull(cvr, -1000000000.0)
        != ifNull(
            round(100.0 * conversions / nullIf(clicks, 0), 4),
            -1000000000.0
        )
    ) = 0
FROM campaign_kpi

UNION ALL

SELECT
    'KPI: CPA formula',
    countIf(
        ifNull(cpa, -1000000000.0)
        != ifNull(
            round(toFloat64(spend) / nullIf(conversions, 0), 2),
            -1000000000.0
        )
    ) = 0
FROM campaign_kpi

UNION ALL

SELECT
    'KPI: ROI formula',
    countIf(
        ifNull(roi, -1000000000.0)
        != ifNull(
            round(100.0 * toFloat64(revenue - spend) / nullIf(toFloat64(spend), 0), 4),
            -1000000000.0
        )
    ) = 0
FROM campaign_kpi;


-- 8. Проверка наличия граничных случаев

SELECT
    'KPI: zero denominator scenarios' AS test_name,
    countIf(clicks = 0) > 0
        AND countIf(conversions = 0) > 0
        AND countIf(spend = 0) > 0 AS test_result
FROM campaign_kpi;


-- 9. Проверка настройки TTL

SELECT
    'Storage: TTL configured' AS test_name,
    countIf(
        positionCaseInsensitive(create_table_query, 'TTL') > 0
    ) = 2 AS test_result
FROM system.tables
WHERE database = currentDatabase()
  AND name IN ('raw_ads_events', 'campaign_kpi');