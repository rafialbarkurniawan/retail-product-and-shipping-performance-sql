WITH LineSales AS (
    SELECT
        od.OrderID,
        o.OrderDate,
        od.ProductID,
        od.Quantity,
        od.UnitPrice,
        od.Discount,
        od.Quantity * od.UnitPrice * (1.0 - od.Discount) AS NetSales
    FROM "Order Details" od
    INNER JOIN Orders o
        ON od.OrderID = o.OrderID
),
MonthlySales AS (
    SELECT
        strftime('%Y-%m', OrderDate) AS SalesMonth,
        SUM(NetSales) AS NetSales
    FROM LineSales
    WHERE OrderDate IS NOT NULL
    GROUP BY strftime('%Y-%m', OrderDate)
)
SELECT
    SalesMonth,
    ROUND(NetSales, 2) AS NetSales
FROM MonthlySales
ORDER BY SalesMonth ASC;