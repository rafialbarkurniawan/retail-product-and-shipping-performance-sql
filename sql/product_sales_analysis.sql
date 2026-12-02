WITH LineSales AS (
    SELECT
        od.OrderID,
        od.ProductID,
        od.Quantity,
        od.UnitPrice,
        od.Discount,
        od.Quantity * od.UnitPrice * (1.0 - od.Discount) AS NetSales
    FROM "Order Details" od
)
SELECT
    p.ProductName,
    c.CategoryName,
    SUM(ls.Quantity) AS Total_Units_Sold,
    ROUND(SUM(ls.NetSales), 2) AS Total_Net_Sales
FROM LineSales ls
INNER JOIN Products p
    ON ls.ProductID = p.ProductID
INNER JOIN Categories c
    ON p.CategoryID = c.CategoryID
GROUP BY
    p.ProductID,
    p.ProductName,
    c.CategoryName
ORDER BY Total_Net_Sales DESC;