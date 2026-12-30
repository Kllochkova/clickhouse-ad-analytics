USE ad_analytics;


-- 1. Справочник рекламных каналов

CREATE TABLE IF NOT EXISTS channels (
    channel_id UInt32,
    channel_name String,
    channel_type LowCardinality(String)
)
ENGINE = MergeTree
ORDER BY channel_id;


-- 2. Справочник рекламных кампаний

CREATE TABLE IF NOT EXISTS campaigns (
    campaign_id UInt32,
    campaign_name String,
    channel_id UInt32,
    start_date Date,
    end_date Date,
    daily_budget Decimal(14, 2),
    target_audience LowCardinality(String)
)
ENGINE = MergeTree
ORDER BY campaign_id;


-- 3. Сырые рекламные события

CREATE TABLE IF NOT EXISTS raw_ads_events (
    event_id UInt64,
    event_date Date,
    campaign_id UInt32,
    channel_id UInt32,

    event_type Enum8(
        'impression' = 1,
        'click' = 2,
        'conversion' = 3
    ),

    cost Decimal(14, 2),
    revenue Decimal(14, 2),

    device LowCardinality(String),
    country LowCardinality(String)
)
ENGINE = MergeTree

PARTITION BY toYYYYMM(event_date)

ORDER BY (
    campaign_id,
    event_date,
    channel_id,
    event_id
)

TTL event_date + INTERVAL 180 DAY DELETE;


-- 4. Итоговая витрина рекламных кампаний

CREATE TABLE IF NOT EXISTS campaign_kpi (
    campaign_id UInt32,
    event_date Date,
    channel_id UInt32,

    impressions UInt64,
    clicks UInt64,
    conversions UInt64,

    spend Decimal(18, 2),
    revenue Decimal(18, 2),

    ctr Nullable(Float64),
    cvr Nullable(Float64),
    cpa Nullable(Float64),
    roi Nullable(Float64)
)
ENGINE = MergeTree

PARTITION BY toYYYYMM(event_date)

ORDER BY (
    campaign_id,
    event_date,
    channel_id
)

TTL event_date + INTERVAL 180 DAY DELETE;