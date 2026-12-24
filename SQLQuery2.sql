-->Q1. Total delivered orders
SELECT COUNT(*) AS Delivered_Orders
FROM clean_orders
WHERE status = 'DELIVERED'
  AND is_test = 0;

  -->Q2. Net GMV by city
SELECT city_clean,
       SUM(gmv) AS Net_GMV
FROM clean_orders
WHERE status IN ('DELIVERED', 'REFUNDED')
  AND timestamp_ist >= '2026-09-28'
  AND is_test = 0
GROUP BY city_clean
ORDER BY Net_GMV DESC;

USE Zippto_Night_Owl;
GO

SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE';

SELECT TOP 10 *
FROM dbo.orders;

SELECT COUNT(DISTINCT order_id) AS Total_Delivered_Orders
FROM dbo.orders
WHERE status = 'DELIVERED';

SELECT COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'orders';

SELECT TOP 5 *
FROM dbo.orders;

USE Zippto_Night_Owl;
GO

SELECT COUNT(*) AS Total_Delivered_Orders
FROM dbo.orders
WHERE status = 'DELIVERED';

SELECT COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'orders';

USE Zippto_Night_Owl;
GO

SELECT
    city,
    SUM(gmv) AS Total_GMV
FROM dbo.orders
WHERE status = 'DELIVERED'
  AND is_test = 0
GROUP BY city
ORDER BY Total_GMV DESC;

USE Zippto_Night_Owl;
GO

SELECT TOP 10
    city,
    gmv,
    status,
    is_test
FROM dbo.orders;

SELECT
    city,
    SUM(gmv) AS Total_GMV
FROM dbo.orders
WHERE status = 'DELIVERED'
GROUP BY city
ORDER BY SUM(gmv) DESC;

SELECT
    city,
    SUM(gmv) AS Total_GMV
FROM dbo.orders
WHERE status = 'DELIVERED'
  AND is_test = 0
GROUP BY city
ORDER BY Total_GMV DESC;

SELECT
    COLUMN_NAME,
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'orders'
AND COLUMN_NAME IN ('gmv', 'is_test', 'status');

SELECT TOP 10
    gmv,
    is_test,
    status
FROM dbo.orders;

SELECT
    city,
    SUM(TRY_CONVERT(DECIMAL(18,2), gmv)) AS Total_GMV
FROM dbo.orders
WHERE status = 'DELIVERED'
  AND is_test = 'False'
GROUP BY city
ORDER BY Total_GMV DESC;

SELECT TOP 10
    created_at
FROM dbo.orders;

SELECT *
FROM dbo.orders
WHERE created_at LIKE '%T%';


SELECT COUNT(*) AS UTC_Timestamp_Rows
FROM dbo.orders
WHERE created_at LIKE '%T%';

WITH CleanedOrders AS
(
    SELECT
        order_id,
        status,
        is_test,
        CASE
            WHEN created_at LIKE '%T%Z'
            THEN DATEADD(
                MINUTE,
                330,
                TRY_CONVERT(DATETIME2, REPLACE(created_at, 'T', ' '), 127)
            )
            ELSE TRY_CONVERT(DATETIME2, created_at)
        END AS Order_Time_IST
    FROM dbo.orders
),
ClassifiedOrders AS
(
    SELECT *,
        CASE
            WHEN CAST(Order_Time_IST AS TIME) >= '00:00:00'
             AND CAST(Order_Time_IST AS TIME) < '04:00:00'
            THEN 'Night'
            ELSE 'Day'
        END AS Order_Period
    FROM CleanedOrders
    WHERE status = 'DELIVERED'
      AND is_test = 'False'
      AND Order_Time_IST IS NOT NULL
)
SELECT
    COUNT(*) AS Total_Orders,
    SUM(CASE WHEN Order_Period = 'Night' THEN 1 ELSE 0 END) AS Night_Orders,
    CAST(
        100.0 * SUM(CASE WHEN Order_Period = 'Night' THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Night_Order_Percentage
FROM ClassifiedOrders;

WITH CleanedOrders AS
(
    SELECT
        order_id,
        gmv,
        CASE
            WHEN created_at LIKE '%T%Z'
            THEN DATEADD(
                MINUTE, 330,
                TRY_CONVERT(
                    DATETIME2,
                    REPLACE(created_at, 'T', ' '),
                    127
                )
            )
            ELSE TRY_CONVERT(DATETIME2, created_at)
        END AS Order_Time_IST
    FROM dbo.orders
    WHERE status = 'DELIVERED'
      AND is_test = 'False'
),
ClassifiedOrders AS
(
    SELECT *,
        CASE
            WHEN CAST(Order_Time_IST AS TIME) < '04:00:00'
            THEN 'Night'
            ELSE 'Day'
        END AS Order_Period
    FROM CleanedOrders
    WHERE Order_Time_IST IS NOT NULL
)
SELECT
    Order_Period,
    COUNT(*) AS Total_Orders,
    CAST(AVG(TRY_CONVERT(DECIMAL(18,2), gmv)) AS DECIMAL(10,2)) AS AOV
FROM ClassifiedOrders
GROUP BY Order_Period;

WITH CleanedOrders AS
(
    SELECT
        order_id,
        promised_minutes,
        delivered_minutes,
        CASE
            WHEN created_at LIKE '%T%Z'
            THEN DATEADD(
                MINUTE, 330,
                TRY_CONVERT(
                    DATETIME2,
                    REPLACE(created_at, 'T', ' '),
                    127
                )
            )
            ELSE TRY_CONVERT(DATETIME2, created_at)
        END AS Order_Time_IST
    FROM dbo.orders
    WHERE status = 'DELIVERED'
      AND is_test = 'False'
),
ClassifiedOrders AS
(
    SELECT *,
        CASE
            WHEN CAST(Order_Time_IST AS TIME) < '04:00:00'
            THEN 'Night'
            ELSE 'Day'
        END AS Order_Period
    FROM CleanedOrders
    WHERE Order_Time_IST IS NOT NULL
)
SELECT
    Order_Period,
    COUNT(*) AS Total_Orders,
    SUM(
        CASE
            WHEN delivered_minutes <= promised_minutes
            THEN 1 ELSE 0
        END
    ) AS On_Time_Orders,
    CAST(
        100.0 * SUM(
            CASE
                WHEN delivered_minutes <= promised_minutes
                THEN 1 ELSE 0
            END
        ) / COUNT(*) AS DECIMAL(10,2)
    ) AS On_Time_Percentage
FROM ClassifiedOrders
GROUP BY Order_Period;

SELECT COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'stores';

WITH CleanOrders AS
(
    SELECT
        o.order_id,
        o.store_id,
        o.gmv,
        o.discount,
        o.delivery_fee,
        o.promised_minutes,
        o.delivered_minutes,
        CASE
            WHEN o.created_at LIKE '%T%Z'
            THEN CAST(
                SWITCHOFFSET(
                    TRY_CONVERT(DATETIMEOFFSET, o.created_at, 127),
                    '+05:30'
                ) AS DATETIME2
            )
            ELSE TRY_CONVERT(DATETIME2, o.created_at)
        END AS Order_Time_IST
    FROM dbo.orders o
    WHERE o.status = 'DELIVERED'
      AND o.is_test = 'False'
),
LaunchOrders AS
(
    SELECT
        c.*,
        DATEPART(HOUR, c.Order_Time_IST) AS Order_Hour,
        CAST(c.Order_Time_IST AS DATE) AS Order_Date,
        CASE
            WHEN DATEPART(HOUR, c.Order_Time_IST) BETWEEN 0 AND 3
            THEN 'Night'
            ELSE 'Day'
        END AS Period
    FROM CleanOrders c
    WHERE c.Order_Time_IST >= '2026-09-28T00:00:00'
),
NightStoreOrders AS
(
    SELECT
        store_id,
        Order_Date,
        COUNT(*) AS Night_Order_Count
    FROM LaunchOrders
    WHERE Period = 'Night'
      AND store_id IN
      (
          SELECT store_id
          FROM dbo.stores
          WHERE night_enabled = 1
      )
    GROUP BY store_id, Order_Date
),
StoreNightCosts AS
(
    SELECT
        SUM(2300.0) AS Total_Night_Store_Cost
    FROM dbo.stores s
    CROSS JOIN
    (
        SELECT DISTINCT Order_Date
        FROM LaunchOrders
        WHERE Period = 'Night'
    ) d
    WHERE s.night_enabled = 1
),
OrderCosts AS
(
    SELECT
        l.*,
        CASE
            WHEN l.Order_Hour BETWEEN 0 AND 3 THEN 58
            WHEN l.Order_Hour IN (4, 5, 22, 23) THEN 42
            ELSE 34
        END AS Rider_Cost,
        7.0 AS Packaging_Cost,
        CASE
            WHEN l.Period = 'Night' AND s.night_enabled = 1
            THEN 2300.0 / NULLIF(n.Night_Order_Count, 0)
            ELSE 0
        END AS Store_Cost_Per_Order,
        0.22 * (l.gmv - l.discount) + l.delivery_fee AS Net_Revenue
    FROM LaunchOrders l
    LEFT JOIN dbo.stores s
        ON l.store_id = s.store_id
    LEFT JOIN NightStoreOrders n
        ON l.store_id = n.store_id
       AND l.Order_Date = n.Order_Date
)
SELECT
    Period,
    COUNT(*) AS Total_Orders,
    CAST(AVG(
        Net_Revenue - Rider_Cost - Packaging_Cost - Store_Cost_Per_Order
    ) AS DECIMAL(18,2)) AS Contribution_Margin_Per_Order
FROM OrderCosts
GROUP BY Period
ORDER BY CASE WHEN Period = 'Night' THEN 1 ELSE 2 END;

SELECT
    COUNT(*) AS Duplicate_Rows
FROM dbo.orders
WHERE order_id IN
(
    SELECT order_id
    FROM dbo.orders
    GROUP BY order_id
    HAVING COUNT(*) > 1
);

SELECT
    SUM(Duplicate_Count - 1) AS Actual_Duplicate_Rows
FROM
(
    SELECT
        order_id,
        COUNT(*) AS Duplicate_Count
    FROM dbo.orders
    GROUP BY order_id
    HAVING COUNT(*) > 1
) AS Duplicates;

WITH DuplicateCheck AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY created_at
        ) AS rn
    FROM dbo.orders
)
SELECT TOP 20
    order_id,
    created_at,
    status,
    gmv,
    is_test,
    rn
FROM DuplicateCheck
WHERE rn > 1
ORDER BY order_id;

SELECT
    COUNT(*) AS Total_Stores,
    SUM(CASE WHEN night_enabled = 1 THEN 1 ELSE 0 END)
        AS Night_Enabled_Stores
FROM dbo.stores;

WITH CleanDates AS
(
    SELECT DISTINCT
        CASE
            WHEN created_at LIKE '%T%Z'
            THEN CAST(
                SWITCHOFFSET(
                    TRY_CONVERT(DATETIMEOFFSET, created_at, 127),
                    '+05:30'
                ) AS DATE
            )
            ELSE CAST(TRY_CONVERT(DATETIME2, created_at) AS DATE)
        END AS Order_Date
    FROM dbo.orders
    WHERE status = 'DELIVERED'
      AND is_test = 'False'
)
SELECT
    COUNT(*) AS Total_Distinct_Dates
FROM CleanDates
WHERE Order_Date >= '2026-09-28';

WITH ParsedOrders AS
(
    SELECT
        *,
        CASE
            WHEN created_at LIKE '%T%Z'
            THEN CAST(
                SWITCHOFFSET(
                    TRY_CONVERT(DATETIMEOFFSET, created_at, 127),
                    '+05:30'
                ) AS DATETIME2
            )
            ELSE TRY_CONVERT(DATETIME2, created_at)
        END AS Order_Time_IST
    FROM dbo.orders
),
RankedOrders AS
(
    SELECT *,
        ROW_NUMBER() OVER
        (
            PARTITION BY order_id
            ORDER BY Order_Time_IST
        ) AS rn
    FROM ParsedOrders
),
UniqueOrders AS
(
    SELECT *
    FROM RankedOrders
    WHERE rn = 1
),
DateBounds AS
(
    SELECT
        CAST('2026-09-28' AS DATE) AS StartDate,
        MAX(CAST(Order_Time_IST AS DATE)) AS EndDate
    FROM UniqueOrders
    WHERE Order_Time_IST >= '2026-09-28'
      AND is_test = 'False'
),
Calendar AS
(
    SELECT StartDate AS Order_Date
    FROM DateBounds

    UNION ALL

    SELECT DATEADD(DAY, 1, Order_Date)
    FROM Calendar
    CROSS JOIN DateBounds
    WHERE Order_Date < EndDate
),
CleanOrders AS
(
    SELECT
        u.order_id,
        u.store_id,
        u.gmv,
        u.discount,
        u.delivery_fee,
        DATEPART(HOUR, u.Order_Time_IST) AS Order_Hour,
        CASE
            WHEN DATEPART(HOUR, u.Order_Time_IST) BETWEEN 0 AND 3
            THEN 'Night'
            ELSE 'Day'
        END AS Period
    FROM UniqueOrders u
    WHERE u.rn = 1
      AND u.status = 'DELIVERED'
      AND u.is_test = 'False'
      AND u.Order_Time_IST >= '2026-09-28'
),
OrderMargins AS
(
    SELECT
        c.*,
        0.22 * (
            TRY_CONVERT(DECIMAL(18,2), c.gmv)
            - TRY_CONVERT(DECIMAL(18,2), c.discount)
        )
        + TRY_CONVERT(DECIMAL(18,2), c.delivery_fee)
        - CASE
            WHEN c.Order_Hour BETWEEN 0 AND 3 THEN 58
            WHEN c.Order_Hour IN (4, 5, 22, 23) THEN 42
            ELSE 34
          END
        - 7.0 AS Margin_Before_Store_Cost
    FROM CleanOrders c
),
NightStoreCost AS
(
    SELECT
        COUNT(*) * 2300.0 *
        (
            SELECT COUNT(*)
            FROM dbo.stores
            WHERE night_enabled = 1
        ) AS Total_Night_Store_Cost
    FROM Calendar
)
SELECT
    m.Period,
    COUNT(*) AS Total_Orders,
    CAST(
        (
            SUM(m.Margin_Before_Store_Cost)
            - CASE
                WHEN m.Period = 'Night'
                THEN MAX(n.Total_Night_Store_Cost)
                ELSE 0
              END
        ) / COUNT(*) AS DECIMAL(18,2)
    ) AS Contribution_Margin_Per_Order
FROM OrderMargins m
CROSS JOIN NightStoreCost n
GROUP BY m.Period
ORDER BY
    CASE WHEN m.Period = 'Night' THEN 1 ELSE 2 END
OPTION (MAXRECURSION 0);

WITH ParsedOrders AS
(
    SELECT *,
        CASE
            WHEN created_at LIKE '%T%Z'
            THEN CAST(
                SWITCHOFFSET(
                    TRY_CONVERT(DATETIMEOFFSET, created_at, 127),
                    '+05:30'
                ) AS DATETIME2
            )
            ELSE TRY_CONVERT(DATETIME2, created_at)
        END AS Order_Time_IST
    FROM dbo.orders
),
RankedOrders AS
(
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY Order_Time_IST
        ) AS rn
    FROM ParsedOrders
),
NightOrders AS
(
    SELECT
        o.order_id,
        o.city,
        o.store_id,
        CAST(o.Order_Time_IST AS DATE) AS Order_Date,
        DATEPART(HOUR, o.Order_Time_IST) AS Order_Hour,
        TRY_CONVERT(DECIMAL(18,2), o.gmv) AS GMV,
        TRY_CONVERT(DECIMAL(18,2), o.discount) AS Discount,
        TRY_CONVERT(DECIMAL(18,2), o.delivery_fee) AS Delivery_Fee
    FROM RankedOrders o
    WHERE o.rn = 1
      AND o.status = 'DELIVERED'
      AND o.is_test = 'False'
      AND o.Order_Time_IST >= '2026-09-28'
      AND DATEPART(HOUR, o.Order_Time_IST) BETWEEN 0 AND 3
),
StoreNightCounts AS
(
    SELECT
        store_id,
        Order_Date,
        COUNT(*) AS Night_Order_Count
    FROM NightOrders
    GROUP BY store_id, Order_Date
),
CityMargins AS
(
    SELECT
        n.city,
        n.order_id,
        (
            0.22 * (n.GMV - n.Discount)
            + n.Delivery_Fee
            - CASE
                WHEN n.Order_Hour BETWEEN 0 AND 3 THEN 58
              END
            - 7
            - CASE
                WHEN s.night_enabled = 1
                THEN 2300.0 / NULLIF(c.Night_Order_Count, 0)
                ELSE 0
              END
        ) AS Contribution_Margin
    FROM NightOrders n
    LEFT JOIN dbo.stores s
        ON n.store_id = s.store_id
    LEFT JOIN StoreNightCounts c
        ON n.store_id = c.store_id
       AND n.Order_Date = c.Order_Date
)
SELECT
    city,
    COUNT(*) AS Night_Orders,
    CAST(AVG(Contribution_Margin) AS DECIMAL(18,2))
        AS Contribution_Margin_Per_Night_Order
FROM CityMargins
GROUP BY city
ORDER BY Contribution_Margin_Per_Night_Order ASC;

WITH ParsedOrders AS
(
    SELECT *,
        CASE
            WHEN created_at LIKE '%T%Z'
            THEN CAST(
                SWITCHOFFSET(
                    TRY_CONVERT(DATETIMEOFFSET, created_at, 127),
                    '+05:30'
                ) AS DATETIME2
            )
            ELSE TRY_CONVERT(DATETIME2, created_at)
        END AS Order_Time_IST
    FROM dbo.orders
),
RankedOrders AS
(
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY Order_Time_IST
        ) AS rn
    FROM ParsedOrders
),
CustomerNightOrders AS
(
    SELECT
        customer_id,
        COUNT(*) AS Night_Order_Count
    FROM RankedOrders
    WHERE rn = 1
      AND status = 'DELIVERED'
      AND is_test = 'False'
      AND Order_Time_IST >= '2026-09-28'
      AND DATEPART(HOUR, Order_Time_IST) BETWEEN 0 AND 3
    GROUP BY customer_id
)
SELECT
    COUNT(*) AS Night_Customers,
    SUM(CASE WHEN Night_Order_Count >= 2 THEN 1 ELSE 0 END)
        AS Repeat_Customers,
    CAST(
        100.0 * SUM(CASE WHEN Night_Order_Count >= 2 THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Night_Repeat_Rate_Percentage
FROM CustomerNightOrders;

WITH ParsedOrders AS
(
    SELECT *,
        CASE
            WHEN created_at LIKE '%T%Z'
            THEN CAST(
                SWITCHOFFSET(
                    TRY_CONVERT(DATETIMEOFFSET, created_at, 127),
                    '+05:30'
                ) AS DATETIME2
            )
            ELSE TRY_CONVERT(DATETIME2, created_at)
        END AS Order_Time_IST
    FROM dbo.orders
),
RankedOrders AS
(
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY Order_Time_IST
        ) AS rn
    FROM ParsedOrders
),
DeliveredOrders AS
(
    SELECT
        order_id,
        CASE
            WHEN DATEPART(HOUR, Order_Time_IST) BETWEEN 0 AND 3
            THEN 'Night'
            ELSE 'Day'
        END AS Period,
        TRY_CONVERT(DECIMAL(18,2), gmv) AS GMV
    FROM RankedOrders
    WHERE rn = 1
      AND status = 'DELIVERED'
      AND is_test = 'False'
      AND Order_Time_IST >= '2026-09-28'
),
Refunds AS
(
    SELECT
        order_id,
        ABS(TRY_CONVERT(DECIMAL(18,2), gmv)) AS Refund_GMV
    FROM dbo.orders
    WHERE status = 'REFUNDED'
),
RefundSummary AS
(
    SELECT
        d.Period,
        SUM(d.GMV) AS Total_GMV,
        SUM(ISNULL(r.Refund_GMV, 0)) AS Refunded_GMV
    FROM DeliveredOrders d
    LEFT JOIN Refunds r
        ON d.order_id = r.order_id
    GROUP BY d.Period
)
SELECT
    Period,
    CAST(Total_GMV AS DECIMAL(18,2)) AS Total_GMV,
    CAST(Refunded_GMV AS DECIMAL(18,2)) AS Refunded_GMV,
    CAST(
        100.0 * Refunded_GMV / NULLIF(Total_GMV, 0)
        AS DECIMAL(10,2)
    ) AS Refund_Rate_Percentage
FROM RefundSummary
ORDER BY CASE WHEN Period = 'Night' THEN 1 ELSE 2 END;

SELECT
    status,
    COUNT(*) AS Total_Rows,
    SUM(TRY_CONVERT(DECIMAL(18,2), gmv)) AS Total_GMV
FROM dbo.orders
GROUP BY status
ORDER BY status;

SELECT TOP 20
    order_id,
    status,
    gmv,
    created_at
FROM dbo.orders
WHERE status = 'REFUNDED'
ORDER BY created_at;

WITH ParsedOrders AS
(
    SELECT *,
        CASE
            WHEN created_at LIKE '%T%Z'
            THEN CAST(
                SWITCHOFFSET(
                    TRY_CONVERT(DATETIMEOFFSET, created_at, 127),
                    '+05:30'
                ) AS DATETIME2
            )
            ELSE TRY_CONVERT(DATETIME2, created_at)
        END AS Order_Time_IST
    FROM dbo.orders
),
RankedOrders AS
(
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY Order_Time_IST
        ) AS rn
    FROM ParsedOrders
),
DeliveredOrders AS
(
    SELECT
        order_id,
        CASE
            WHEN DATEPART(HOUR, Order_Time_IST) BETWEEN 0 AND 3
            THEN 'Night'
            ELSE 'Day'
        END AS Period,
        TRY_CONVERT(DECIMAL(18,2), gmv) AS GMV
    FROM RankedOrders
    WHERE rn = 1
      AND status = 'DELIVERED'
      AND is_test = 'False'
      AND Order_Time_IST >= '2026-09-28'
),
RefundTotals AS
(
    SELECT
        LEFT(order_id, LEN(order_id) - 2) AS Original_Order_ID,
        SUM(ABS(TRY_CONVERT(DECIMAL(18,2), gmv))) AS Refund_GMV
    FROM dbo.orders
    WHERE status = 'REFUNDED'
      AND order_id LIKE '%-R'
    GROUP BY LEFT(order_id, LEN(order_id) - 2)
),
RefundSummary AS
(
    SELECT
        d.Period,
        SUM(d.GMV) AS Total_GMV,
        SUM(ISNULL(r.Refund_GMV, 0)) AS Refunded_GMV
    FROM DeliveredOrders d
    LEFT JOIN RefundTotals r
        ON d.order_id = r.Original_Order_ID
    GROUP BY d.Period
)
SELECT
    Period,
    CAST(Total_GMV AS DECIMAL(18,2)) AS Total_GMV,
    CAST(Refunded_GMV AS DECIMAL(18,2)) AS Refunded_GMV,
    CAST(
        100.0 * Refunded_GMV / NULLIF(Total_GMV, 0)
        AS DECIMAL(10,2)
    ) AS Refund_Rate_Percentage
FROM RefundSummary
ORDER BY
    CASE WHEN Period = 'Night' THEN 1 ELSE 2 END;

    SELECT
    SUM(Duplicate_Count - 1) AS Duplicate_Rows_Removed
FROM
(
    SELECT
        order_id,
        COUNT(*) AS Duplicate_Count
    FROM dbo.orders
    GROUP BY order_id
    HAVING COUNT(*) > 1
) AS Duplicates;

SELECT
    COUNT(*) AS UTC_Timestamp_Rows
FROM dbo.orders
WHERE created_at LIKE '%T%Z';

SELECT
    COLUMN_NAME,
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'experiment_assignment';

WITH ParsedOrders AS
(
    SELECT *,
        CASE
            WHEN created_at LIKE '%T%Z'
            THEN CAST(
                SWITCHOFFSET(
                    TRY_CONVERT(DATETIMEOFFSET, created_at, 127),
                    '+05:30'
                ) AS DATETIME2
            )
            ELSE TRY_CONVERT(DATETIME2, created_at)
        END AS Order_Time_IST
    FROM dbo.orders
),
RankedOrders AS
(
    SELECT *,
        ROW_NUMBER() OVER
        (
            PARTITION BY order_id
            ORDER BY created_at
        ) AS rn
    FROM ParsedOrders
),
NightOrders AS
(
    SELECT
        customer_id,
        COUNT(*) AS Night_Order_Count
    FROM RankedOrders
    WHERE rn = 1
      AND status = 'DELIVERED'
      AND is_test = 'False'
      AND Order_Time_IST >= '2026-09-28'
      AND DATEPART(HOUR, Order_Time_IST) BETWEEN 0 AND 3
    GROUP BY customer_id
),
ExperimentResults AS
(
    SELECT
        e.experiment_group,
        COUNT(DISTINCT e.customer_id) AS Assigned_Users,
        SUM(ISNULL(n.Night_Order_Count, 0)) AS Total_Night_Orders,
        CAST(
            1.0 * SUM(ISNULL(n.Night_Order_Count, 0))
            / NULLIF(COUNT(DISTINCT e.customer_id), 0)
            AS DECIMAL(18,4)
        ) AS Night_Orders_Per_User
    FROM dbo.experiment_assignment e
    LEFT JOIN NightOrders n
        ON e.customer_id = n.customer_id
    WHERE e.assigned_at >= '2026-09-28'
    GROUP BY e.experiment_group
)
SELECT *
FROM ExperimentResults
ORDER BY experiment_group;