USE ad_analytics;

TRUNCATE TABLE raw_ads_events;


INSERT INTO raw_ads_events (
    event_id,
    event_date,
    campaign_id,
    channel_id,
    event_type,
    cost,
    revenue,
    device,
    country
)

WITH
    toUInt32(intDiv(number, 9000) + 1)
        AS cid,

    intDiv(number, 100) % 90
        AS day_idx,

    number % 100
        AS impression_idx,

    if(
        cid = 6,
        if(day_idx % 4 = 0, 1, 0),
        arrayElement([12, 9, 7, 5, 3, 0], cid)
            + day_idx % 3
    ) AS click_limit,

    if(
        cid = 6,
        if(day_idx % 12 = 0, 1, 0),
        if(
            day_idx % 5 = 0,
            0,
            intDiv(click_limit, 4)
        )
    ) AS conversion_limit

SELECT
    number * 3 + event_code AS event_id,

    toDate(now('UTC')) - 1 - toInt32(day_idx)
        AS event_date,

    cid AS campaign_id,

    arrayElement([1, 2, 3, 4, 5, 5], cid)
        AS channel_id,

    arrayElement(
        ['impression', 'click', 'conversion'],
        event_code
    ) AS event_type,

    -- Расходы возникают только при клике

    if(
        event_code = 2,
        toDecimal64(
            500 + cityHash64(number, 17) % 1500,
            2
        ) / 100,
        toDecimal64(0, 2)
    ) AS cost,

    -- Доход возникает при конверсии

    if(
        event_code = 3,
        toDecimal64(
            300 + cityHash64(number, 19) % 700,
            2
        ),
        toDecimal64(0, 2)
    ) AS revenue,

    arrayElement(
        ['mobile', 'desktop', 'tablet'],
        cityHash64(number, 21) % 3 + 1
    ) AS device,

    arrayElement(
        ['RU', 'KZ', 'BY', 'AM', 'UZ'],
        cityHash64(number, 23) % 5 + 1
    ) AS country

FROM numbers(54000)

ARRAY JOIN [1, 2, 3] AS event_code

WHERE event_code = 1

   OR (
       event_code = 2
       AND impression_idx < click_limit
   )

   OR (
       event_code = 3
       AND impression_idx < conversion_limit
   );