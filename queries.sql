/*
1. Вывести все параметры, относящиеся к покупкам, которые
совершал Calvin Potter
*/
SELECT * FROM coffe_shop.sales
WHERE customer_name = 'Calvin Potter';

--2. Посчитать средний чек покупателей по дням
SELECT transaction_date, AVG(quantity * unit_price) 
FROM coffe_shop.sales
GROUP BY transaction_date
ORDER BY transaction_date;

/*
3. Преобразуйте дату транзакции в нужный формат: год, месяц, день.
Приведите названия продуктов к стандартному виду в нижнем
регистре 
*/
SELECT
	transaction_date,
	EXTRACT(YEAR FROM transaction_date)::int AS trans_year,
	EXTRACT(MONTH FROM transaction_date)::int AS trans_months,
	EXTRACT(DAY FROM transaction_date)::int AS trans_day,
	LOWER(product_name) AS product_name
FROM coffe_shop.sales;

/*
4. Сделать анализ покупателей и разделить их по категориям.
Посчитать количество транзакций, сделанных каждым
покупателем. Разделить их на категории: Частые гости (>= 23
транзакций), Редкие посетители (< 10 транзакций), Стандартные
посетители (все остальные)
*/
SELECT 
	customer_id, 
	customer_name,
	COUNT(*) AS transactions,
	CASE
		WHEN COUNT(*) >= 23 THEN 'Частый гость'
		WHEN COUNT(*) < 10 THEN 'Редкий посетитель'
		ELSE 'Стандартный посетитель'
	END AS customer_category
FROM coffe_shop.sales
GROUP BY customer_id, customer_name
ORDER BY transactions DESC, customer_id DESC;

/*
5. Посчитать количество уникальных посетителей в каждом магазине
каждый день
*/
SELECT 
	transaction_date, 
	store_address, 
	COUNT(DISTINCT(customer_id)) AS customers
FROM coffe_shop.sales
GROUP BY transaction_date, store_address
ORDER BY store_address;

-- 6. Посчитать количество клиентов по поколениям
SELECT 
	g.generation, 
	COUNT(c.customer_id) AS customer_count
FROM coffe_shop.generations g
LEFT JOIN coffe_shop.customer c ON g.birth_year = c.birth_year
GROUP BY g.generation
ORDER BY customer_count DESC;

/*
7. Найдите топ 10 самых продаваемых товаров каждый день и
проранжируйте их по дням и кол-ву проданных штук
*/
WITH daily_sales AS (
	SELECT 
		s.transaction_date, 
		s.product_id,
		p.product_name,
		SUM(s.quantity) AS qty_sold_per_day
	FROM 
		coffe_shop.sales_receipts s
	JOIN
		coffe_shop.product p ON s.product_id = p.product_id
	GROUP BY 
		s.transaction_date, s.product_id, p.product_name
	ORDER BY 
		transaction_date
),
ranked_sales AS (
    SELECT 
        transaction_date,
        product_id,
        product_name,
        qty_sold_per_day,
        ROW_NUMBER() OVER (PARTITION BY transaction_date ORDER BY qty_sold_per_day DESC) AS rating
    FROM 
        daily_sales
)
SELECT
	transaction_date,
	product_name,
	qty_sold_per_day,
	rating
FROM
	ranked_sales
WHERE
	rating <= 10
ORDER BY
	transaction_date, rating;

/*
8. Выведите только те названия регионов, в которых продавался
продукт “Columbian Medium Roast”, с последней датой продажи
*/
SELECT
	so.neighborhood,
	MAX(sr.transaction_date) AS last_transaction
FROM 
	coffe_shop.sales_receipts sr
JOIN 
	coffe_shop.product p ON sr.product_id = p.product_id
JOIN 
	coffe_shop.sales_outlet so ON sr.sales_outlet_id = so.sales_outlet_id
WHERE 
	p.product_name = 'Columbian Medium Roast'
GROUP BY 
	so.neighborhood;

/*
9. Соберите витрину из следующих полей
Transaction_date, sales_outlet_id, store_address, product_id,
product_name, customer_id, customer_name, gender (заменить на Male,
Female, Not Defined если пустое значение), unit_price, quantity,
line_item_amount
*/
SELECT 
    sr.transaction_date,
    so.sales_outlet_id,
    so.store_address,
    p.product_id,
    p.product_name,
    c.customer_id,
    c.customer_name,
    CASE 
        WHEN c.gender IS NULL OR c.gender = 'UNDEFINED' THEN 'Not Defined'
        WHEN c.gender = 'M' THEN 'Male'
        WHEN c.gender = 'F' THEN 'Female'
        ELSE c.gender
    END,
    sr.unit_price,
    sr.quantity,
    sr.line_item_amount
FROM 
    coffe_shop.sales_receipts sr
JOIN 
    coffe_shop.sales_outlet so ON sr.sales_outlet_id = so.sales_outlet_id
JOIN 
    coffe_shop.product p ON sr.product_id = p.product_id
JOIN 
    coffe_shop.customer c ON sr.customer_id = c.customer_id
ORDER BY 
    sr.transaction_date ASC, so.sales_outlet_id ASC;

/*
10. Найдите разницу между максимальной и минимальной ценой
товара в категории
*/
WITH price_data AS (
    SELECT
        product_category,
        product_type,
        product_name,
        CAST(REPLACE(current_retail_price, '$', '') AS FLOAT) AS retail_price
    FROM coffe_shop.product
),
aggregated_data AS (
    SELECT
        product_category,
        product_type,
        product_name,
		retail_price,
        MAX(retail_price) OVER (PARTITION BY product_category) AS max_price_category,
        MIN(retail_price) OVER (PARTITION BY product_category) AS min_price_category
    FROM price_data
)
SELECT
    product_category,
    product_type,
    product_name,
	retail_price,
    max_price_category,
    min_price_category,
    max_price_category - min_price_category AS difference
FROM aggregated_data
GROUP BY product_category, product_type, product_name, retail_price, max_price_category, min_price_category
ORDER BY product_category;

-- *1. Сделать справочник клиентов. Посчитать возраст клиентов,
-- разделить имя и фамилию на 2 отдельных поля
SELECT 
	customer_id,
	customer_name AS customer_full_name,
	SPLIT_PART(customer_name, ' ', 1) AS customer_name,
    SPLIT_PART(customer_name, ' ', 2) AS customer_surname,
	birthdate,
	CONCAT(
        EXTRACT(YEAR FROM AGE(CAST(birthdate AS DATE))), ' years ', 
        EXTRACT(MONTH FROM AGE(CAST(birthdate AS DATE))), ' months ', 
        EXTRACT(DAY FROM AGE(CAST(birthdate AS DATE))), ' days'
    ) AS customer_age
FROM coffe_shop.customer
ORDER BY customer_id ASC;

-- *2. Используя витрину в качестве табличного выражения или
-- подзапроса, посчитайте количество транзакций по полю gender
WITH sales_data AS (
    SELECT 
        sr.transaction_date,
        so.sales_outlet_id,
        so.store_address,
        p.product_id,
        p.product_name,
        c.customer_id,
        c.customer_name,
        CASE 
            WHEN c.gender IS NULL OR c.gender = 'UNDEFINED' THEN 'Not Defined'
            WHEN c.gender = 'M' THEN 'Male'
            WHEN c.gender = 'F' THEN 'Female'
            ELSE c.gender
        END AS gender,
        sr.unit_price,
        sr.quantity,
        sr.line_item_amount
    FROM 
        coffe_shop.sales_receipts sr
    JOIN 
        coffe_shop.sales_outlet so ON sr.sales_outlet_id = so.sales_outlet_id
    JOIN 
        coffe_shop.product p ON sr.product_id = p.product_id
    JOIN 
        coffe_shop.customer c ON sr.customer_id = c.customer_id
)

SELECT 
    gender,
    COUNT(*) AS transaction_count
FROM 
    sales_data
GROUP BY 
    gender
ORDER BY 
    transaction_count ASC;



