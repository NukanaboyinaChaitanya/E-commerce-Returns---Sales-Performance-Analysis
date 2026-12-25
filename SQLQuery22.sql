
USE Ecommerce;
GO

-- 1. Monthly cancellation analysis

SELECT
    YEAR(InvoiceDate) AS sales_year,
    MONTH(InvoiceDate) AS sales_month,
    COUNT(DISTINCT Invoice) AS cancelled_orders,
    ROUND(ABS(SUM(Sales_Amount)), 2) AS cancellation_value
FROM dbo.cleaned_data
WHERE Transaction_Type = 'Cancellation'
GROUP BY
    YEAR(InvoiceDate),
    MONTH(InvoiceDate)
ORDER BY
    sales_year,
    sales_month;


-- 2. Product-wise cancellation analysis

SELECT
    StockCode,
    Description,
    SUM(ABS(Quantity)) AS cancelled_quantity,
    ROUND(ABS(SUM(Sales_Amount)), 2) AS cancellation_value
FROM dbo.cleaned_data
WHERE Transaction_Type = 'Cancellation'
GROUP BY
    StockCode,
    Description
ORDER BY cancellation_value DESC;


-- 3. Country-wise cancellation analysis

SELECT
    Country,
    COUNT(DISTINCT Invoice) AS cancelled_orders,
    ROUND(ABS(SUM(Sales_Amount)), 2) AS cancellation_value
FROM dbo.cleaned_data
WHERE Transaction_Type = 'Cancellation'
GROUP BY Country
ORDER BY cancellation_value DESC;


-- 4. Average order value

WITH order_summary AS (
    SELECT
        Invoice,
        SUM(Sales_Amount) AS order_amount
    FROM dbo.cleaned_data
    WHERE Transaction_Type = 'Sales'
    GROUP BY Invoice
)
SELECT
    ROUND(AVG(order_amount), 2) AS average_order_value
FROM order_summary;


-- 5. Product cancellation rate by quantity

WITH product_summary AS (
    SELECT
        StockCode,
        Description,
        SUM(CASE
            WHEN Transaction_Type = 'Sales'
            THEN Quantity ELSE 0
        END) AS sold_quantity,

        SUM(CASE
            WHEN Transaction_Type = 'Cancellation'
            THEN ABS(Quantity) ELSE 0
        END) AS cancelled_quantity

    FROM dbo.cleaned_data
    GROUP BY StockCode, Description
)
SELECT
    StockCode,
    Description,
    sold_quantity,
    cancelled_quantity,
    ROUND(
        100.0 * cancelled_quantity /
        NULLIF(sold_quantity, 0), 2
    ) AS cancellation_rate
FROM product_summary
ORDER BY cancellation_rate DESC;


-- 6. Sales by weekday

SELECT
    DATENAME(WEEKDAY, InvoiceDate) AS weekday_name,
    COUNT(DISTINCT Invoice) AS total_orders,
    ROUND(SUM(Sales_Amount), 2) AS total_sales
FROM dbo.cleaned_data
WHERE Transaction_Type = 'Sales'
GROUP BY
    DATENAME(WEEKDAY, InvoiceDate),
    DATEPART(WEEKDAY, InvoiceDate)
ORDER BY DATEPART(WEEKDAY, InvoiceDate);


-- 7. Rank products based on sales

WITH product_sales AS (
    SELECT
        StockCode,
        Description,
        SUM(Sales_Amount) AS total_sales
    FROM dbo.cleaned_data
    WHERE Transaction_Type = 'Sales'
    GROUP BY StockCode, Description
)
SELECT
    StockCode,
    Description,
    ROUND(total_sales, 2) AS total_sales,
    RANK() OVER (
        ORDER BY total_sales DESC
    ) AS sales_rank
FROM product_sales;


-- 8. Rank countries based on sales

WITH country_sales AS (
    SELECT
        Country,
        SUM(Sales_Amount) AS total_sales
    FROM dbo.cleaned_data
    WHERE Transaction_Type = 'Sales'
    GROUP BY Country
)
SELECT
    Country,
    ROUND(total_sales, 2) AS total_sales,
    DENSE_RANK() OVER (
        ORDER BY total_sales DESC
    ) AS country_rank
FROM country_sales;


-- 9. Find the second-highest selling product

WITH product_sales AS (
    SELECT
        StockCode,
        Description,
        SUM(Sales_Amount) AS total_sales
    FROM dbo.cleaned_data
    WHERE Transaction_Type = 'Sales'
    GROUP BY StockCode, Description
),
ranked_products AS (
    SELECT *,
        DENSE_RANK() OVER (
            ORDER BY total_sales DESC
        ) AS sales_rank
    FROM product_sales
)
SELECT
    StockCode,
    Description,
    ROUND(total_sales, 2) AS total_sales
FROM ranked_products
WHERE sales_rank = 2;


-- 10. Customers spending above average

WITH customer_sales AS (
    SELECT
        Customer_ID,
        SUM(Sales_Amount) AS total_spent
    FROM dbo.cleaned_data
    WHERE Transaction_Type = 'Sales'
      AND Customer_ID IS NOT NULL
    GROUP BY Customer_ID
)
SELECT
    Customer_ID,
    ROUND(total_spent, 2) AS total_spent
FROM customer_sales
WHERE total_spent > (
    SELECT AVG(total_spent)
    FROM customer_sales
)
ORDER BY total_spent DESC;


-- 11. Validate sales amount calculation

SELECT
    COUNT(*) AS incorrect_amounts
FROM dbo.cleaned_data
WHERE ABS(Sales_Amount - (Quantity * Price)) > 0.01;


-- 12. Create reporting table

IF OBJECT_ID('dbo.ReturnIQ_Reporting', 'U') IS NOT NULL
    DROP TABLE dbo.ReturnIQ_Reporting;
GO

SELECT *
INTO dbo.ReturnIQ_Reporting
FROM dbo.cleaned_data;
GO


-- 13. Verify reporting table

SELECT COUNT(*) AS reporting_records
FROM dbo.ReturnIQ_Reporting;

SELECT TOP 10 *
FROM dbo.ReturnIQ_Reporting;
GO
