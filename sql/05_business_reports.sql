USE ad_analytics;

-- 1. Топ-5 кампаний по ROI
SELECT
    k.campaign_id,
    c.campaign_name,
    sum(k.impressions) AS total_impressions,
    sum(k.clicks) AS total_clicks,
    sum(k.conversions) AS total_conversions,
    sum(k.spend) AS total_spend,
    sum(k.revenue) AS total_revenue,
    round(100.0 * toFloat64(sum(k.revenue) - sum(k.spend)) / nullIf(toFloat64(sum(k.spend)), 0), 2) AS roi_percent
FROM campaign_kpi k
JOIN campaigns c ON k.campaign_id = c.campaign_id
WHERE k.event_date >= toDate(now('UTC')) - 7
  AND k.event_date < toDate(now('UTC'))
GROUP BY
    k.campaign_id,
    c.campaign_name
ORDER BY roi_percent DESC NULLS LAST
LIMIT 5;

-- 2. Каналы с минимальной стоимостью конверсии
SELECT
    k.channel_id,
    ch.channel_name,
    sum(k.impressions) AS total_impressions,
    sum(k.clicks) AS total_clicks,
    sum(k.conversions) AS total_conversions,
    sum(k.spend) AS total_spend,
    round(
        toFloat64(sum(k.spend))
            / nullIf(sum(k.conversions), 0),
        2
    ) AS cpa_value
FROM campaign_kpi k
JOIN channels ch ON k.channel_id = ch.channel_id
GROUP BY
    k.channel_id,
    ch.channel_name
HAVING sum(k.conversions) > 0
ORDER BY cpa_value ASC NULLS LAST
LIMIT 5;


-- 3. Кампании с низким CTR
SELECT
    k.campaign_id,
    c.campaign_name,
    sum(k.impressions) AS total_impressions,
    sum(k.clicks) AS total_clicks,
    round(100.0 * sum(k.clicks) / nullIf(sum(k.impressions), 0), 4) AS ctr_percent
FROM campaign_kpi k
JOIN campaigns c ON k.campaign_id = c.campaign_id
GROUP BY
    k.campaign_id,
    c.campaign_name
HAVING ctr_percent < 1
ORDER BY ctr_percent;

-- 4. Дневная динамика выбранной кампании
SELECT
    k.event_date,
    c.campaign_name,
    k.impressions,
    k.clicks,
    k.conversions,
    k.spend,
    k.revenue,
    k.revenue - k.spend AS revenue_after_ad_spend,
    k.ctr,
    k.cvr,
    k.cpa,
    k.roi
FROM campaign_kpi k
JOIN campaigns c ON k.campaign_id = c.campaign_id
WHERE k.campaign_id = 1
ORDER BY k.event_date;

-- 5. Контроль исполнения дневного бюджета

SELECT
    k.event_date,
    k.campaign_id,
    c.campaign_name,
    c.daily_budget,
    k.spend,
    c.daily_budget - k.spend AS budget_remaining,
    round(100.0 * toFloat64(k.spend) / nullIf(toFloat64(c.daily_budget), 0), 2) AS budget_utilization_percent,
    multiIf(
        k.spend > c.daily_budget,
        'Превышение бюджета',

        k.spend = c.daily_budget,
        'Бюджет использован полностью',

        'Экономия бюджета'
    ) AS budget_status
FROM campaign_kpi k
JOIN campaigns c ON k.campaign_id = c.campaign_id
WHERE k.event_date >= toDate(now('UTC')) - 7
  AND k.event_date < toDate(now('UTC'))
ORDER BY
    k.event_date DESC,
    budget_utilization_percent DESC;