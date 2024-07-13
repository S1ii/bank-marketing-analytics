-- 1.1. Общая конверсия кампании
SELECT 
    COUNT(*) AS total_clients,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
    ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
FROM bank_marketing;

-- 1.2. Статистика по числовым полям
SELECT
    'age' AS metric,
    MIN(age) AS min_val,
    MAX(age) AS max_val,
    ROUND(AVG(age), 1) AS avg_val,
    PERCENTILE_CONT (0.5) WITHIN GROUP (
        ORDER BY age
    ) AS median_val
FROM bank_marketing
UNION ALL
SELECT
    'duration',
    MIN(duration),
    MAX(duration),
    ROUND(AVG(duration), 1),
    PERCENTILE_CONT (0.5) WITHIN GROUP (
        ORDER BY duration
    )
FROM bank_marketing
UNION ALL
SELECT
    'campaign',
    MIN(campaign),
    MAX(campaign),
    ROUND(AVG(campaign), 1),
    PERCENTILE_CONT (0.5) WITHIN GROUP (
        ORDER BY campaign
    )
FROM bank_marketing;

-- 2.1. Конверсия по типу занятости (профессии)
SELECT 
    job,
    COUNT(*) AS total,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
    ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
FROM bank_marketing
GROUP BY job
ORDER BY conversion_rate DESC;

-- 2.2. Конверсия по уровню образования
SELECT 
    education,
    COUNT(*) AS total,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
    ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
FROM bank_marketing
GROUP BY education
ORDER BY conversion_rate DESC;

-- 2.3. Конверсия по возрастным группам
SELECT 
    CASE 
        WHEN age BETWEEN 18 AND 25 THEN '18-25'
        WHEN age BETWEEN 26 AND 35 THEN '26-35'
        WHEN age BETWEEN 36 AND 45 THEN '36-45'
        WHEN age BETWEEN 46 AND 55 THEN '46-55'
        WHEN age BETWEEN 56 AND 65 THEN '56-65'
        ELSE '65+'
    END AS age_group,
    COUNT(*) AS total,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
    ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
FROM bank_marketing
GROUP BY age_group
ORDER BY 
    CASE age_group 
        WHEN '18-25' THEN 1
        WHEN '26-35' THEN 2
        WHEN '36-45' THEN 3
        WHEN '46-55' THEN 4
        WHEN '56-65' THEN 5
        ELSE 6
    END;

-- 3.1. Конверсия по количеству контактов
SELECT 
    CASE 
        WHEN campaign = 1 THEN '1'
        WHEN campaign = 2 THEN '2'
        WHEN campaign = 3 THEN '3'
        WHEN campaign BETWEEN 4 AND 5 THEN '4-5'
        WHEN campaign BETWEEN 6 AND 10 THEN '6-10'
        ELSE '>10'
    END AS campaign_group,
    COUNT(*) AS total,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
    ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
FROM bank_marketing
GROUP BY campaign_group
ORDER BY 
    CASE campaign_group 
        WHEN '1' THEN 1
        WHEN '2' THEN 2
        WHEN '3' THEN 3
        WHEN '4-5' THEN 4
        WHEN '6-10' THEN 5
        ELSE 6
    END;

-- 3.2. Конверсия по месяцам
SELECT 
    month,
    COUNT(*) AS total,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
    ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
FROM bank_marketing
GROUP BY month
ORDER BY conversion_rate DESC;

-- 3.3. Конверсия по дням недели
SELECT 
    day_of_week,
    COUNT(*) AS total,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
    ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
FROM bank_marketing
GROUP BY day_of_week
ORDER BY 
    CASE day_of_week 
        WHEN 'mon' THEN 1
        WHEN 'tue' THEN 2
        WHEN 'wed' THEN 3
        WHEN 'thu' THEN 4
        WHEN 'fri' THEN 5
    END;

-- 4.1. Ранжирование профессий по конверсии
SELECT 
    job,
    total,
    converted,
    conversion_rate,
    RANK() OVER (ORDER BY conversion_rate DESC) AS rank_by_conversion,
    DENSE_RANK() OVER (ORDER BY conversion_rate DESC) AS dense_rank
FROM (
    SELECT 
        job,
        COUNT(*) AS total,
        SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
        ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
    FROM bank_marketing
    GROUP BY job
) AS job_stats;

-- 4.2. Накопительная сумма конверсий по месяцам
WITH monthly_stats AS (
    SELECT 
        month,
        COUNT(*) AS total,
        SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted
    FROM bank_marketing
    GROUP BY month
)
SELECT 
    month,
    total,
    converted,
    SUM(converted) OVER (ORDER BY 
        CASE month 
            WHEN 'jan' THEN 1 WHEN 'feb' THEN 2 WHEN 'mar' THEN 3
            WHEN 'apr' THEN 4 WHEN 'may' THEN 5 WHEN 'jun' THEN 6
            WHEN 'jul' THEN 7 WHEN 'aug' THEN 8 WHEN 'sep' THEN 9
            WHEN 'oct' THEN 10 WHEN 'nov' THEN 11 WHEN 'dec' THEN 12
        END
    ) AS cumulative_converted,
    ROUND(converted::NUMERIC / total * 100, 2) AS monthly_conversion
FROM monthly_stats;

-- 4.3. Сравнение с предыдущим месяцем (LAG)
WITH monthly_stats AS (
    SELECT 
        month,
        COUNT(*) AS total,
        SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
        ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
    FROM bank_marketing
    GROUP BY month
)
SELECT 
    month,
    conversion_rate,
    LAG(conversion_rate) OVER (ORDER BY 
        CASE month 
            WHEN 'jan' THEN 1 WHEN 'feb' THEN 2 WHEN 'mar' THEN 3
            WHEN 'apr' THEN 4 WHEN 'may' THEN 5 WHEN 'jun' THEN 6
            WHEN 'jul' THEN 7 WHEN 'aug' THEN 8 WHEN 'sep' THEN 9
            WHEN 'oct' THEN 10 WHEN 'nov' THEN 11 WHEN 'dec' THEN 12
        END
    ) AS prev_month_rate,
    conversion_rate - COALESCE(LAG(conversion_rate) OVER (ORDER BY 
        CASE month 
            WHEN 'jan' THEN 1 WHEN 'feb' THEN 2 WHEN 'mar' THEN 3
            WHEN 'apr' THEN 4 WHEN 'may' THEN 5 WHEN 'jun' THEN 6
            WHEN 'jul' THEN 7 WHEN 'aug' THEN 8 WHEN 'sep' THEN 9
            WHEN 'oct' THEN 10 WHEN 'nov' THEN 11 WHEN 'dec' THEN 12
        END
    ), 0) AS rate_change
FROM monthly_stats;

-- 5.1. Комплексный анализ с несколькими CTE
WITH 
-- Общая конверсия
overall AS (
    SELECT 
        ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS avg_conversion
    FROM bank_marketing
),

-- Конверсия по профессиям
job_conversion AS (
    SELECT 
        job,
        COUNT(*) AS total,
        SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
        ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
    FROM bank_marketing
    GROUP BY job
),

-- Сегментация по эффективности
job_segments AS (
    SELECT
        j.*,
        o.avg_conversion,
        CASE
            WHEN j.conversion_rate > o.avg_conversion * 1.5 THEN 'Высокая эффективность'
            WHEN j.conversion_rate > o.avg_conversion THEN 'Выше среднего'
            WHEN j.conversion_rate > o.avg_conversion * 0.5 THEN 'Ниже среднего'
            ELSE 'Низкая эффективность'
        END AS segment
    FROM job_conversion j
        CROSS JOIN overall o
)

SELECT
    job,
    total,
    converted,
    conversion_rate,
    avg_conversion AS benchmark,
    segment
FROM job_segments
ORDER BY conversion_rate DESC;

-- 6.1. Профессии с конверсией выше средней
SELECT 
    job,
    total,
    conversion_rate
FROM (
    SELECT 
        job,
        COUNT(*) AS total,
        ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
    FROM bank_marketing
    GROUP BY job
) AS job_stats
WHERE conversion_rate > (
    SELECT ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2)
    FROM bank_marketing
)
ORDER BY conversion_rate DESC;

-- 6.2. Клиенты с высокой вероятностью конверсии
-- (основано на характеристиках высококонверсионных сегментов)
SELECT COUNT(*) AS high_potential_clients
FROM bank_marketing
WHERE
    -- Профессия с высокой конверсией
    job IN ('student', 'retired')
    -- ИЛИ успех на предыдущей кампании
    OR poutcome = 'success'
    -- ИЛИ молодёжь/пожилые без кредитных проблем
    OR (
        age < 25
        OR age > 60
    )
    AND "default" = 'no';

-- 7.1. Конверсия по группам длительности
SELECT 
    CASE 
        WHEN duration < 60 THEN '<1 мин'
        WHEN duration BETWEEN 60 AND 180 THEN '1-3 мин'
        WHEN duration BETWEEN 181 AND 300 THEN '3-5 мин'
        WHEN duration BETWEEN 301 AND 600 THEN '5-10 мин'
        ELSE '>10 мин'
    END AS duration_group,
    COUNT(*) AS total,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
    ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate,
    ROUND(AVG(duration), 0) AS avg_duration_sec
FROM bank_marketing
GROUP BY duration_group
ORDER BY 
    CASE duration_group 
        WHEN '<1 мин' THEN 1
        WHEN '1-3 мин' THEN 2
        WHEN '3-5 мин' THEN 3
        WHEN '5-10 мин' THEN 4
        ELSE 5
    END;

-- 8.1. Анализ результата предыдущей кампании
SELECT 
    poutcome AS previous_outcome,
    COUNT(*) AS total,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
    ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
FROM bank_marketing
GROUP BY poutcome
ORDER BY conversion_rate DESC;

-- 8.2. Влияние времени с последнего контакта
SELECT 
    CASE 
        WHEN pdays = 999 THEN 'Нет предыдущего контакта'
        WHEN pdays <= 7 THEN '1 неделя'
        WHEN pdays <= 30 THEN '1 месяц'
        WHEN pdays <= 90 THEN '3 месяца'
        ELSE '>3 месяцев'
    END AS days_since_contact,
    COUNT(*) AS total,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS converted,
    ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS conversion_rate
FROM bank_marketing
GROUP BY days_since_contact
ORDER BY 
    CASE days_since_contact 
        WHEN '1 неделя' THEN 1
        WHEN '1 месяц' THEN 2
        WHEN '3 месяца' THEN 3
        WHEN '>3 месяцев' THEN 4
        ELSE 5
    END;

-- 9.1. Executive Summary
WITH metrics AS (
    SELECT 
        COUNT(*) AS total_clients,
        SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END) AS total_converted,
        ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS overall_conversion,
        ROUND(AVG(duration), 0) AS avg_duration,
        ROUND(AVG(campaign), 1) AS avg_contacts
    FROM bank_marketing
),
top_job AS (
    SELECT job, ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS rate
    FROM bank_marketing GROUP BY job ORDER BY rate DESC LIMIT 1
),
top_month AS (
    SELECT month, ROUND(SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)::NUMERIC / COUNT(*) * 100, 2) AS rate
    FROM bank_marketing GROUP BY month ORDER BY rate DESC LIMIT 1
)

SELECT 
    'Всего клиентов' AS metric, m.total_clients::TEXT AS value FROM metrics m
UNION ALL
SELECT 'Успешных конверсий', m.total_converted::TEXT FROM metrics m
UNION ALL
SELECT 'Общая конверсия (%)', m.overall_conversion::TEXT FROM metrics m
UNION ALL
SELECT 'Средняя длительность звонка (сек)', m.avg_duration::TEXT FROM metrics m
UNION ALL
SELECT 'Среднее количество контактов', m.avg_contacts::TEXT FROM metrics m
UNION ALL
SELECT 'Лучшая профессия', j.job || ' (' || j.rate || '%)' FROM top_job j
UNION ALL
SELECT 'Лучший месяц', mo.month || ' (' || mo.rate || '%)' FROM top_month mo;