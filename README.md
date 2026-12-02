# Retail Product & Shipping Performance Analysis

## 1. Project Overview

This project analyzes retail product sales and order shipping performance using the **Northwind SQLite** database. Acting from the perspective of a **Junior Data Analyst**, the analysis leverages modular **SQL Common Table Expressions (CTEs)** to break down complex multi-stage queries—separating line-level revenue calculations and shipping date logic from higher-level business aggregations.

The repository includes:

- Modular CTE-based SQL queries for monthly revenue trends, product/category performance, and carrier shipping efficiency.

- Data quality verification queries to ensure accuracy across row counts, discount ranges, and total revenue reconciliation.

- A business analysis report (`report.txt`) summarizing key findings, limitations, and actionable recommendations.

## 2. Business Problem

Management and the operations team at an online retail company need data-driven answers to evaluate revenue drivers and fulfillment reliability. Specifically, this project addresses five core business questions:

1. **Category Performance:** Which product category generates the highest net sales value after discounts?

2. **Product Performance:** Which individual products contribute the largest share of net sales?

3. **Monthly Sales Trends:** How does net sales revenue change from month to month?

4. **Shipping Duration:** What is the average time from order placement (`OrderDate`) to shipment (`ShippedDate`) by shipping carrier?

5. **Shipping Reliability:** How many orders were shipped after the customer's requested date (`RequiredDate`)?

## 3. Dataset Source & MIT License

- **Source Repository:** [Northwind-SQLite3 — GitHub](https://github.com/jpwhite3/northwind-SQLite3)

- **Alternative Download Page:** [Northwind — DemoDB Downloads](https://demodb.org/)

- **Database File:** `database/northwind.db` (or equivalent SQLite database file)

- **License:** **MIT License** (for the repository version used). Please retain the original license notice and attribution when distributing copies or derivative works of the database.

## 4. Tools Used

- **Database Engine:** SQLite 3

- **SQL Client / IDE:** DB Browser for SQLite (used for query execution, validation, and result inspection)

- **Query Techniques:** Common Table Expressions (`WITH`), `INNER JOIN`, `LEFT JOIN`, date functions (`strftime`, `julianday`, `date`), conditional aggregation (`CASE WHEN`), and `ROUND`.

- **Documentation & Reporting:** Markdown (`README.md`), Plain Text (`report.txt`), and JSON (`product_sales_analysis.json`).

## 5. Database Structure

The analysis centers on five core relational tables in the Northwind schema:

| Table Name            | Primary Key            | Foreign Keys                          | Key Columns Used                                                 | Description                                                                                                         |
| --------------------- | ---------------------- | ------------------------------------- | ---------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| **`Orders`**          | `OrderID`              | `CustomerID`, `EmployeeID`, `ShipVia` | `OrderID`, `OrderDate`, `RequiredDate`, `ShippedDate`, `ShipVia` | Stores order header metadata, order dates, required delivery dates, actual shipped dates, and assigned shipper IDs. |
| **`"Order Details"`** | `(OrderID, ProductID)` | `OrderID`, `ProductID`                | `OrderID`, `ProductID`, `UnitPrice`, `Quantity`, `Discount`      | Stores line-item transactions, unit prices, quantities ordered, and discount percentages (`0.0` to `0.25`).         |
| **`Products`**        | `ProductID`            | `SupplierID`, `CategoryID`            | `ProductID`, `ProductName`, `CategoryID`, `UnitPrice`            | Contains the product catalog and maps each SKU to its product category.                                             |
| **`Categories`**      | `CategoryID`           | —                                     | `CategoryID`, `CategoryName`                                     | Defines the 8 high-level product categories (e.g., Beverages, Dairy Products, Meat/Poultry).                        |
| **`Shippers`**        | `ShipperID`            | —                                     | `ShipperID`, `CompanyName`                                       | Lists the 3 third-party logistics carriers (`United Package`, `Federal Shipping`, `Speedy Express`).                |

### Entity Relationships

- `"Order Details".OrderID` $\rightarrow$ `Orders.OrderID` (Many-to-One)

- `"Order Details".ProductID` $\rightarrow$ `Products.ProductID` (Many-to-One)

- `Products.CategoryID` $\rightarrow$ `Categories.CategoryID` (Many-to-One)

- `Orders.ShipVia` $\rightarrow$ `Shippers.ShipperID` (Many-to-One)

## 6. CTE Queries & Explanations

### Query 1: Monthly Net Sales Trend

**Explanation:**

- **`LineSales` CTE:** Joins `"Order Details"` with `Orders` and calculates net revenue per line item using `Quantity * UnitPrice * (1.0 - Discount)`.

- **`MonthlySales` CTE:** Extracts the `YYYY-MM` period from `OrderDate` using `strftime('%Y-%m', OrderDate)` and aggregates net sales per month.

- **Final `SELECT`:** Rounds `NetSales` to 2 decimal places and orders results chronologically.

```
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

```

### Query 2: Product & Category Sales Analysis

**Explanation:**

- **`LineSales` CTE:** Isolates the net revenue calculation for each line item in `"Order Details"`.

- **Final `SELECT`:** Joins `LineSales` to `Products` and `Categories` to compute total units sold (`SUM(ls.Quantity)`) and total net revenue (`ROUND(SUM(ls.NetSales), 2)`) per product, sorted from highest to lowest net sales.

```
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

```

### Query 3: Shipping Duration & Reliability by Carrier

**Explanation:**

- **`ShippingMetrics` CTE:** Filters for shipped orders (`ShippedDate IS NOT NULL`), calculates fulfillment lead time in days (`julianday(ShippedDate) - julianday(OrderDate)`), and flags orders shipped past their promised date (`CASE WHEN date(ShippedDate) > date(RequiredDate) THEN 1 ELSE 0 END`).

- **Final `SELECT`:** Joins `ShippingMetrics` with `Shippers` to aggregate total shipped orders, average days to ship, and total late shipments per carrier.

```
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

```

## 7. Screenshots of Analysis Results

> _Note: Place the exported query screenshots in an `images/` folder (or the project root) to render them directly in GitHub._

### A. Data Validation Checks

- **Total Orders (`16,282` rows):**
  `screenshots/total_orders.png`

- **Total Order Details (`609,283` rows):**
  `screenshots/total_order_details.png`

- **Discount Range (`0.0` to `0.25`):**
  `screenshots/discount_range.png`

### B. Analytical Query Outputs

- **Monthly Net Sales Trend (`136` months returned):**
  `screenshots/monthly_net_sales.png`

- **Shipping Performance by Carrier (`3` carriers returned):**
  `screenshots/shipping_performance.png`

- **Product Sales Analysis (`77` products exported):**
  Stored in `json/product_sales_analysis.json`.

## 8. Validated Insights

### Data Quality Validation Summary

- **Order & Line-Item Completeness:** Verified `16,282` total orders (`16,261` shipped orders with non-null `ShippedDate`) and `609,283` line items in `"Order Details"` with no missing or duplicated join records.

- **Discount Integrity:** Confirmed all discount rates fall cleanly between `0.0` (0%) and `0.25` (25%).

### Key Business Findings

1. **Category Performance:**
   - **Beverages** is the #1 revenue-generating category with **\$92,163,407.67** in net sales (`2,428,961` units), followed by **Dairy Products** (**\$65,118,076.77**) and **Meat/Poultry** (**\$64,881,147.97**).

2. **Product Performance:**
   - **Côte de Blaye** (_Beverages_) leads all 77 products with **\$53,265,895.23** in net sales (`202,234` units), generating **57.8%** of total Beverages revenue and more than double the #2 product, **Thüringer Rostbratwurst** (**\$24,623,469.23**).

   - Across all 77 products, unit volume is tightly clustered between `197,673` and `206,213` units—meaning revenue differences are driven primarily by unit price and discount rates rather than sales volume.

3. **Monthly Sales Trends:**
   - Across the **136-month** timeframe, net sales show clear month-to-month fluctuations rather than steady linear growth—for example, rising from **\$2,066,219.40** (`2012-07`) to **\$3,556,875.79** (`2012-08`), dipping through autumn, peaking at **\$3,577,936.85** in December (`2012-12`), and cooling in `2013-01` (**\$3,075,418.29**) and `2013-02` (**\$2,964,192.86**).

4. **Shipping Duration (`OrderDate` to `ShippedDate`):**
   - Average turnaround time from order to shipment is nearly identical across all three carriers:
     - **United Package:** `7.78` days (`5,475` shipped orders)

     - **Federal Shipping:** `7.82` days (`5,455` shipped orders)

     - **Speedy Express:** `7.92` days (`5,331` shipped orders)

5. **Shipping Reliability (`ShippedDate > RequiredDate`):**
   - A total of **3,542 out of 16,261 shipped orders (21.78%)** were shipped after the customer's `RequiredDate`:
     - **United Package:** `1,187` late shipments (`21.68%`)

     - **Federal Shipping:** `1,182` late shipments (`21.67%`)

     - **Speedy Express:** `1,173` late shipments (`22.00%`)

   - Because late-shipment rates are virtually uniform (\~21.7%–22.0%) across all carriers, delays point toward internal warehouse fulfillment lead times or tight `RequiredDate` targets rather than a single carrier issue.

## 9. Analytical Limitations

- **Simulated Training Dataset:** Northwind is a synthetic sample database created for SQL practice; uniform patterns (such as consistent unit sales across all products) reflect synthetic data generation rather than organic retail demand.

- **Net Revenue vs. Profit:** Calculated net sales (`Quantity * UnitPrice * (1 - Discount)`) represent post-discount revenue, not net profit.

- **Absence of Cost Data:** The database does not contain Cost of Goods Sold (COGS), warehouse handling costs, or carrier freight expenses required to compute profit margins.

- **Shipped Date vs. Customer Delivery Date:** `ShippedDate` measures when an order leaves the warehouse, not when it is physically delivered to the customer.

- **Correlation vs. Causation in Carrier Turnaround:** Small differences in `AvgDaysToShip` across carriers do not prove that a specific carrier caused delays, as internal warehouse picking/packing speed and inventory availability also impact `ShippedDate`.
