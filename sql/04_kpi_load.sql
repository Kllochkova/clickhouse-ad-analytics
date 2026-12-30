USE ad_analytics;

TRUNCATE TABLE campaign_kpi;


INSERT INTO campaign_kpi (
    campaign_id,
    event_date,
    channel_id,
    impressions,
    clicks,
    conversions,
    spend,
    revenue,
    ctr,
    cvr,
    cpa,
    roi
)

SELECT
    campaign_id,
    event_date,
    channel_id,

    impressions,
    clicks,
    conversions,

    total_spend AS spend,
    total_revenue AS revenue,

    -- CTR: клики / показы

    round(
        100.0 * clicks
            / nullIf(impressions, 0),
        4
    ) AS ctr,

    -- CVR: конверсии / клики

    round(
        100.0 * conversions
            / nullIf(clicks, 0),
        4
    ) AS cvr,

    -- CPA: расходы / конверсии

    round(
        toFloat64(total_spend)
            / nullIf(conversions, 0),
        2
    ) AS cpa,

    -- ROI: доходность рекламы

    round(
        100.0 *
        toFloat64(total_revenue - total_spend)
            / nullIf(toFloat64(total_spend), 0),
        4
    ) AS roi

FROM (
    SELECT
        campaign_id,
        event_date,
        channel_id,

        countIf(event_type = 'impression')
            AS impressions,

        countIf(event_type = 'click')
            AS clicks,

        countIf(event_type = 'conversion')
            AS conversions,

        sum(cost) AS total_spend,

        sum(revenue) AS total_revenue

    FROM raw_ads_events

    GROUP BY
        campaign_id,
        event_date,
        channel_id
);