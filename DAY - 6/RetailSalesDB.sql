CREATE DATABASE RetailSalesDB;
GO

USE RetailSalesDB;
GO

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    email VARCHAR(100),
    phone VARCHAR(30),
    city VARCHAR(50)
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category_name VARCHAR(50),
    list_price DECIMAL(10, 2)
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT FOREIGN KEY REFERENCES customers(customer_id),
    order_date DATE,
    shipped_date DATE,
    is_paid BIT
);

CREATE TABLE order_items (
    order_id INT FOREIGN KEY REFERENCES orders(order_id),
    item_id INT,
    product_id INT FOREIGN KEY REFERENCES products(product_id),
    quantity INT,
    list_price DECIMAL(10, 2),
    discount DECIMAL(4, 2),
    PRIMARY KEY (order_id, item_id)
);

INSERT INTO customers VALUES
(1, 'Arun', 'Kumar', 'arun.kumar@gmail.com', '(987) 654-3210', 'Chennai'),
(2, 'Priya', 'Sharma', 'priya.sharma@yahoo.com', '(912) 345-6789', 'Salem'),
(3, 'Karthik', 'Raja', 'karthik_invalid_email', '98765-abc-12', 'Coimbatore'),
(4, 'Divya', 'Nair', 'divya.nair@outlook.com', NULL, 'Chennai'),
(5, 'Rahul', 'Verma', 'rahul.verma@gmail.com', '(998) 877-6655', 'Salem'),
(6, 'Sneha', 'Iyer', 'sneha.iyer@gmail.com', NULL, 'Madurai');

INSERT INTO products VALUES
(101, 'Mountain Pro Bike', 'Mountain Bikes', 25000.00),
(102, 'City Cruiser', 'Cruisers', 12000.00),
(103, 'Speedster Road Bike', 'Road Bikes', 32000.00),
(104, 'Kids Fun Cycle', 'Children Bicycles', 6500.00),
(105, 'Volt E-Bike', 'Electric Bikes', 45000.00),
(106, 'Trail Master', 'Mountain Bikes', 18000.00);

INSERT INTO orders VALUES
(1001, 1, '2026-01-10', '2026-01-12', 1),
(1002, 1, '2026-01-25', '2026-01-27', 1),
(1003, 1, '2026-02-14', '2026-02-16', 1),
(1004, 1, '2026-03-05', '2026-03-07', 1),
(1005, 2, '2026-01-15', '2026-01-18', 1),
(1006, 2, '2026-02-20', NULL, 0),
(1007, 3, '2026-03-10', '2026-03-12', 1),
(1008, 4, '2026-03-10', NULL, 0);

INSERT INTO order_items VALUES
(1001, 1, 101, 1, 25000.00, 0.10),
(1001, 2, 104, 2, 6500.00, 0.05),
(1002, 1, 103, 1, 32000.00, 0.00),
(1003, 1, 105, 1, 45000.00, 0.10),
(1004, 1, 102, 2, 12000.00, 0.05),
(1005, 1, 106, 1, 18000.00, 0.00),
(1006, 1, 104, 1, 6500.00, 0.00),
(1007, 1, 105, 2, 45000.00, 0.15),
(1008, 1, 102, 1, 12000.00, 0.00);

SELECT TOP 5 p.product_name, SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_name
ORDER BY total_revenue DESC;

SELECT YEAR(o.order_date) AS sales_year, MONTH(o.order_date) AS sales_month,
       SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS monthly_sales
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY YEAR(o.order_date), MONTH(o.order_date)
ORDER BY sales_year, sales_month;

SELECT c.customer_id, c.first_name + ' ' + c.last_name AS customer_name, COUNT(o.order_id) AS total_orders
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING COUNT(o.order_id) > 3
ORDER BY total_orders DESC;

SELECT c.city, AVG(t.order_total) AS avg_basket_value
FROM customers c
JOIN (
    SELECT o.customer_id, o.order_id, SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS order_total
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY o.customer_id, o.order_id
) t ON c.customer_id = t.customer_id
GROUP BY c.city
ORDER BY avg_basket_value DESC;

SELECT o.order_id, o.customer_id, o.order_date, o.is_paid
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.is_paid = 0 OR oi.order_id IS NULL;

SELECT c.customer_id, c.first_name, c.last_name, c.email
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

WITH cat_rev AS (
    SELECT p.category_name, SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS revenue
    FROM products p
    JOIN order_items oi ON p.product_id = oi.product_id
    GROUP BY p.category_name
)
SELECT category_name, ROUND(revenue, 2) AS revenue,
       ROUND(revenue * 100.0 / SUM(revenue) OVER (), 2) AS revenue_share_pct
FROM cat_rev
ORDER BY revenue_share_pct DESC;

SELECT TOP 1 o.order_date, SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS daily_sales
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.order_date
ORDER BY daily_sales DESC;

SELECT o.order_id, UPPER(CONCAT(c.first_name, ' ', c.last_name)) AS customer_name,
       FORMAT(o.order_date, 'dd-MMM-yyyy') AS order_date,
       DATEDIFF(DAY, o.order_date, COALESCE(o.shipped_date, GETDATE())) AS days_taken,
       ROUND(SUM(oi.quantity * oi.list_price * (1 - oi.discount)), 2) AS total_amount
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.order_id, c.first_name, c.last_name, o.order_date, o.shipped_date;

SELECT customer_id, email, phone
FROM customers
WHERE NOT REGEXP_LIKE(email, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
   OR (phone IS NOT NULL AND NOT REGEXP_LIKE(phone, '^\([0-9]{3}\) [0-9]{3}-[0-9]{4}$'));

SELECT customer_id, REGEXP_REPLACE(COALESCE(phone, ''), '[^0-9]', '') AS clean_phone,
       REGEXP_REPLACE(TRIM(email), '\s+', '') AS clean_email
FROM customers;

SELECT COUNT(*) AS total_rows, COUNT(phone) AS non_null_phone
FROM customers;

DECLARE @vals TABLE (n INT);
INSERT INTO @vals VALUES (10), (20), (NULL);

SELECT COUNT(*) AS cnt_all, COUNT(n) AS cnt_n, AVG(n) AS avg_n
FROM @vals;