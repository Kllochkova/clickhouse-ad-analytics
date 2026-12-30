USE ad_analytics;

TRUNCATE TABLE campaigns;
TRUNCATE TABLE channels;


-- 1. Рекламные каналы

INSERT INTO channels VALUES
    (1, 'Контекстная реклама', 'Paid Search'),
    (2, 'Социальные сети', 'Paid Social'),
    (3, 'Email-маркетинг', 'Email'),
    (4, 'Партнёрская программа', 'Affiliate'),
    (5, 'Медийная реклама', 'Display');


-- 2. Маркетинговые кампании

INSERT INTO campaigns (
    campaign_id,
    campaign_name,
    channel_id,
    start_date,
    end_date,
    daily_budget,
    target_audience
)
SELECT
    toUInt32(number + 1),

    arrayElement(
        [
            'Поисковая реклама',
            'Продвижение в соцсетях',
            'Email-рассылка',
            'Партнёрские продажи',
            'Имиджевая кампания',
            'Медийный эксперимент'
        ],
        number + 1
    ),

    arrayElement(
        [1, 2, 3, 4, 5, 5],
        number + 1
    ),

    toDate(now('UTC')) - 90,
    toDate(now('UTC')) - 1,

    arrayElement(
        [100, 160, 100, 90, 60, 10],
        number + 1
    ),

    arrayElement(
        [
            'Массовая аудитория',
            'Молодёжь',
            'Постоянные клиенты',
            'Новые клиенты',
            'Премиум',
            'Тестовая аудитория'
        ],
        number + 1
    )

FROM numbers(6);