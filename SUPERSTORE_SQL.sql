DROP DATABASE superstore_project;
CREATE DATABASE superstore_project;
USE superstore_project;

CREATE TABLE superstore_sales (
`Row ID` INT,
`Order ID` VARCHAR(30),
`Order Date` DATE,
`Ship Date` DATE,
`Ship Mode` VARCHAR(30),
`Customer ID` VARCHAR(30),
`Customer Name` VARCHAR(100),
Segment VARCHAR(30),
Country VARCHAR(80),
City VARCHAR(100),
State VARCHAR(100),
`Postal Code` VARCHAR(15),
Region VARCHAR(30),
`Product ID` VARCHAR(30),
Category VARCHAR(50),
`Sub-Category` VARCHAR(50),
`Product Name` VARCHAR(255),
Sales DECIMAL(15,4),
Quantity INT,
Discount DECIMAL(8,4),
Profit DECIMAL(15,4)
);


-- 1. Create backup
CREATE TABLE superstore_sales_backup AS
SELECT * FROM superstore_sales;


-- 2. Disable safe update mode
SET SQL_SAFE_UPDATES = 0;


-- 3. Clean Order Date and Ship Date
UPDATE superstore_sales
SET `Order Date` = STR_TO_DATE(
    TRIM(`Order Date`), '%c/%e/%Y'
);

UPDATE superstore_sales
SET `Ship Date` = STR_TO_DATE(
    TRIM(`Ship Date`), '%c/%e/%Y'
);


-- 4. Clean Sales
UPDATE superstore_sales
SET Sales = REPLACE(
    REPLACE(TRIM(Sales), '$', ''), ',', ''
);


-- 5. Clean Profit
UPDATE superstore_sales
SET Profit =
CASE
    WHEN Profit LIKE '(%'
    THEN CONCAT('-', REPLACE(
        REPLACE(REPLACE(REPLACE(
            TRIM(Profit), '$', ''), ',', ''), '(', ''), ')', ''))
    ELSE REPLACE(REPLACE(TRIM(Profit), '$', ''), ',', '')
END;


-- 6. Clean Discount
UPDATE superstore_sales
SET Discount = CAST(
    REPLACE(TRIM(Discount), '%', '')
    AS DECIMAL(5,2)
) / 100;


-- 7. Change column data types
ALTER TABLE superstore_sales
MODIFY COLUMN `Row ID` INT,
MODIFY COLUMN `Order Date` DATE,
MODIFY COLUMN `Ship Date` DATE,
MODIFY COLUMN `Postal Code` VARCHAR(20),
MODIFY COLUMN `Quantity` INT,
MODIFY COLUMN `Sales` DECIMAL(12,2),
MODIFY COLUMN `Profit` DECIMAL(12,2),
MODIFY COLUMN `Discount` DECIMAL(5,4);


-- 8. Verify data types
DESCRIBE superstore_sales;


-- 9. Verify total records
SELECT COUNT(*) AS total_rows
FROM superstore_sales;


-- 10. Creating a alternative table for import
DROP TABLE superstore_recovered_stage ;
CREATE TABLE superstore_recovered_stage
LIKE superstore_sales_backup;


-- 11. Inspecting is that new table imported
SELECT COUNT(*) AS recovered_count
FROM superstore_recovered_stage;


-- 12. Checking what is  the row count of recoverd data
SELECT COUNT(*) AS already_existing
FROM superstore_recovered_stage r
JOIN superstore_sales s
ON r.`Row ID` = s.`Row ID`;


-- 13. Insertiing the new 300 rows into allready existing table
INSERT INTO superstore_sales
SELECT *
FROM superstore_recovered_stage;


-- 14. Inspecting total_record , uniuque_id , first_id , last_id
SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT `Row ID`) AS unique_ids,
    MIN(`Row ID`) AS first_id,
    MAX(`Row ID`) AS last_id
FROM superstore_sales;


-- 15. Validating if there  is any missing values in Row_id , Order_date , Ship_Date
SELECT `Row ID`, COUNT(*) AS occurrences
FROM superstore_sales
GROUP BY `Row ID`
HAVING COUNT(*) > 1;
SELECT COUNT(*) AS missing_row_ids
FROM superstore_sales
WHERE `Row ID` IS NULL;
SELECT COUNT(*) AS invalid_ship_dates
FROM superstore_sales
WHERE `Ship Date` < `Order Date`;


-- 16. Overall business KPIs
SELECT
ROUND(SUM(Sales), 2) AS total_sales,
ROUND(SUM(Profit), 2) AS total_profit,
COUNT(DISTINCT `Order ID`) AS total_orders,
COUNT(DISTINCT `Customer ID`) AS total_customers
FROM superstore_sales;

-- 17. Monthly sales and profit trend
SELECT DATE_FORMAT(`Order Date`, '%Y-%m') AS order_month,
ROUND(SUM(Sales), 2) AS total_sales,
ROUND(SUM(Profit), 2) AS total_profit
FROM superstore_sales
GROUP BY DATE_FORMAT(`Order Date`, '%Y-%m')
ORDER BY order_month;

-- 18. Category performance
SELECT Category,
ROUND(SUM(Sales), 2) AS sales,
ROUND(SUM(Profit), 2) AS profit,
SUM(Quantity) AS units
FROM superstore_sales
GROUP BY Category
ORDER BY sales DESC;


-- 19. Top 10 customers by sales
SELECT `Customer ID`, `Customer Name`,
ROUND(SUM(Sales), 2) AS total_sales,
ROUND(SUM(Profit), 2) AS total_profit
FROM superstore_sales
GROUP BY `Customer ID`, `Customer Name`
ORDER BY total_sales DESC
LIMIT 10;

-- 20. Loss-making products
SELECT `Product ID`, `Product Name`,
ROUND(SUM(Sales), 2) AS total_sales,
ROUND(SUM(Profit), 2) AS total_profit
FROM superstore_sales
GROUP BY `Product ID`, `Product Name`
HAVING SUM(Profit) < 0
ORDER BY total_profit ASC
LIMIT 20;

-- 21. Discount impact on profitability
SELECT Discount,
COUNT(*) AS line_items,
ROUND(SUM(Sales), 2) AS sales,
ROUND(SUM(Profit), 2) AS profit,
ROUND(AVG(Profit), 2) AS avg_profit_per_line
FROM superstore_sales
GROUP BY Discount
ORDER BY Discount;