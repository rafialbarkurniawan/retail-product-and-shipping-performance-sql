WITH ShippingMetrics AS (
    SELECT
        OrderID,
        ShipVia,
        OrderDate,
        RequiredDate,
        ShippedDate,
        julianday(ShippedDate) - julianday(OrderDate) AS DaysToShip,
        CASE
            WHEN date(ShippedDate) > date(RequiredDate) THEN 1
            ELSE 0
        END AS ShippedAfterRequired
    FROM Orders
    WHERE ShippedDate IS NOT NULL
      AND OrderDate IS NOT NULL
      AND RequiredDate IS NOT NULL
)
SELECT
    s.CompanyName AS Shipper,
    COUNT(*) AS ShippedOrders,
    ROUND(AVG(sm.DaysToShip), 2) AS AvgDaysToShip,
    SUM(sm.ShippedAfterRequired) AS OrdersShippedAfterRequired
FROM ShippingMetrics sm
LEFT JOIN Shippers s
    ON sm.ShipVia = s.ShipperID
GROUP BY
    sm.ShipVia,
    s.CompanyName
ORDER BY OrdersShippedAfterRequired DESC;