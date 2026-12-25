
USE Ecommerce;
GO

-- Check the imported data
SELECT TOP 10 *
FROM dbo.cleaned_data;

-- Total records in the dataset
SELECT COUNT(*) AS total_records
FROM dbo.cleaned_data;


-- Check for duplicate transactions
SELECT
    COUNT(*) AS duplicate_records
FROM (
    SELECT
        Invoice,
        StockCode,
        Description,
        Quantity,
        InvoiceDate,
        Price,
        Customer_ID,
        Country,
        ROW_NUMBER() OVER (
            PARTITION BY
                Invoice, StockCode, Description,
                Quantity, InvoiceDate, Price,
                Customer_ID, Country
            ORDER BY Invoice
        ) AS row_num
    FROM dbo.cleaned_data
) AS duplicates
WHERE row_num > 1;


-- Check missing values
SELECT
    COUNT(CASE WHEN Description IS NULL THEN 1 END)
        AS missing_description,
    COUNT(CASE WHEN Customer_ID IS NULL THEN 1 END)
        AS missing_customer_id,
    COUNT(CASE WHEN InvoiceDate IS NULL THEN 1 END)
        AS missing_invoice_date
FROM dbo.cleaned_data;


-- Check transaction types
SELECT
    Transaction_Type,
    COUNT(*) AS total_transactions
FROM dbo.cleaned_data
GROUP BY Transaction_Type;


-- Overall sales performance
SELECT
    ROUND(SUM(CASE
        WHEN Transaction_Type = 'Sales'
        THEN Sales_Amount ELSE 0
    END), 2) AS gross_sales,

    ROUND(ABS(SUM(CASE
        WHEN Transaction_Type = 'Cancellation'
        THEN Sales_Amount ELSE 0
    END)), 2) AS cancellation_value,

    ROUND(SUM(Sales_Amount), 2) AS net_transaction_value
FROM dbo.cleaned_data;


-- Monthly sales performance
SELECT
    YEAR(InvoiceDate) AS sales_year,
    MONTH(InvoiceDate) AS sales_month,
    ROUND(SUM(Sales_Amount), 2) AS monthly_sales
FROM dbo.cleaned_data
WHERE Transaction_Type = 'Sales'
GROUP BY
    YEAR(InvoiceDate),
    MONTH(InvoiceDate)
ORDER BY
    sales_year,
    sales_month;


-- Top selling products
SELECT TOP 10
    StockCode,
    Description,
    ROUND(SUM(Sales_Amount), 2) AS total_sales
FROM dbo.cleaned_data
WHERE Transaction_Type = 'Sales'
GROUP BY StockCode, Description
ORDER BY total_sales DESC;


-- Sales by country
SELECT
    Country,
    ROUND(SUM(Sales_Amount), 2) AS total_sales
FROM dbo.cleaned_data
WHERE Transaction_Type = 'Sales'
GROUP BY Country
ORDER BY total_sales DESC;


-- Top customers
SELECT TOP 10
    Customer_ID,
    ROUND(SUM(Sales_Amount), 2) AS total_spent
FROM dbo.cleaned_data
WHERE Transaction_Type = 'Sales'
    AND Customer_ID IS NOT NULL
GROUP BY Customer_ID
ORDER BY total_spent DESC;
