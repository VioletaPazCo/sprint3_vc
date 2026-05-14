-- SPRINT 3
-- Ejercicio 1: Creación capa lógica Silver utilizando codigo SQL (CREATE SCHEMA).
	CREATE SCHEMA `sprint3-analytics-v-correa.sprint3_silver`
	OPTIONS (
	  location = 'EU',
	  description = 'Dataset para la capa silver del sprint 3'
	);
	
-- Ejercicio 2
	-- Creación tabla --> transactions_raw
	CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-v-correa.sprint3_bronze.transactions_raw`
	OPTIONS (
	  format = 'CSV',
	  uris = ['gs://bootcamp-data-analytics-public/ERP/transactions.csv'],
	  field_delimiter = ';',
	  skip_leading_rows = 1;
	  
	-- Creación tabla --> companies_raw
	CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-v-correa.sprint3_bronze.companies_raw`
	(
	  company_id STRING,
	  company_name STRING,
	  phone STRING,
	  email STRING,
	  country STRING,
	  website STRING
	)
	OPTIONS (
	  format = 'CSV',
	  uris = ['gs://bootcamp-data-analytics-public/ERP/companies.csv'],
	  skip_leading_rows = 1;
	 
	-- American Users
	CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-v-correa.sprint3_bronze.american_users_raw`
	OPTIONS (
	  format = 'CSV',
	  uris = ['gs://bootcamp-data-analytics-public/CRM/american_users.csv'],
	  skip_leading_rows = 1;
	
	-- European Users
	CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-v-correa.sprint3_bronze.european_users_raw`
	OPTIONS (
	  format = 'CSV',
	  uris = ['gs://bootcamp-data-analytics-public/CRM/european_users.csv'],
	  skip_leading_rows = 1;
	
	-- Credit Cards
	CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-v-correa.sprint3_bronze.credit_cards_raw`
	OPTIONS (
	  format = 'CSV',
	  uris = ['gs://bootcamp-data-analytics-public/CRM/credit_cards.csv'],
	  skip_leading_rows = 1);

-- Ejercicio 4:
	--a) Código SQL con IA
	CREATE OR REPLACE TABLE `sprint3-analytics-v-correa.sprint3_bronze.transactions_raw_native`
	AS
	SELECT *
	FROM `sprint3-analytics-v-correa.sprint3_bronze.transactions_raw`;
	
	--b) Auditoría de costos
	SELECT id
	FROM `sprint3-analytics-v-correa.sprint3_bronze.transactions_raw`;

	SELECT id
	FROM `sprint3-analytics-v-correa.sprint3_bronze.transactions_raw_native`;
	
	-- Limit 10
	SELECT * 
	FROM `sprint3-analytics-v-correa.sprint3_bronze.transactions_raw_native` 
	LIMIT 10;
	
	SELECT * 
	FROM `sprint3-analytics-v-correa.sprint3_bronze.transactions_raw` 
	LIMIT 10;

-- Ejercicio 5: Tu jefe quiere saber cuáles fueron los 5 días con mayores ingresos del año 2021 
	SELECT 
		DATE(timestamp) AS fecha, 
		ROUND(SUM(amount), 2) AS ingresos
	FROM `sprint3-analytics-v-correa.sprint3_bronze.transactions_raw_native` 
	WHERE EXTRACT(YEAR FROM timestamp) = 2021
		AND declined = 0 
	GROUP BY fecha
	ORDER BY ingresos DESC
	LIMIT 5;

-- Ejercicio 6: Lista el nombre, país y fecha de las transacciones realizadas por empresas que realizaron operaciones entre 100 y 200 euros 
-- en alguna de estas fechas: 29-04-2015, 20-07-2018 o 13-03-2024.
	SELECT 
		c.company_name AS empresa, 
		c.country AS pais, 
		DATE(t.timestamp) AS fecha,
    ROUND(t.amount,2) AS importe
	FROM `sprint3-analytics-v-correa.sprint3_bronze.transactions_raw_native` AS t
	JOIN `sprint3-analytics-v-correa.sprint3_bronze.companies_raw` AS c
	  ON t.business_id = c.company_id
	WHERE t.amount BETWEEN 100 AND 200
	  AND DATE(t.timestamp) IN ('2015-04-29', '2018-07-20', '2024-03-13')
	  AND t.declined = 0
	ORDER BY importe DESC;	
  
-- NIVEL 2
-- Ejercicio 1: crear products_clean
	CREATE OR REPLACE TABLE `sprint3-analytics-v-correa.sprint3_silver.products_clean` AS
	SELECT
		id AS product_id,
		product_name AS name,
		SAFE_CAST(price AS FLOAT64) AS price,
		colour,
		weight,
		SAFE_CAST(REGEXP_REPLACE(warehouse_id, r'^WH-+', '') AS INT64) AS warehouse_id
	FROM 
		`sprint3-analytics-v-correa.sprint3_bronze.products_raw`;

-- Ejercicio 2: crear transactions_clean 
	CREATE OR REPLACE TABLE `sprint3-analytics-v-correa.sprint3_silver.transactions_clean` AS
	SELECT
		id AS transaction_id,
		card_id,
		business_id,
		SAFE_CAST(timestamp AS TIMESTAMP) AS transaction_date,	
		IFNULL(SAFE_CAST(amount AS FLOAT64), 0) AS amount,
		declined,
		product_ids,
		user_id,
		SAFE_CAST(lat AS FLOAT64) AS lat,
		SAFE_CAST(longitude AS FLOAT64) AS longitude,
	FROM 
		`sprint3-analytics-v-correa.sprint3_bronze.transactions_raw`;
	
-- Ejercicio 3: crear users_combined
	CREATE OR REPLACE TABLE `sprint3-analytics-v-correa.sprint3_silver.users_combined` AS
	SELECT 
		id AS user_id, 
		name,
		surname,
		phone,
		email,
		birth_date,
		country,
		city,
		postal_code,
		address,
		'America' AS origin 
	FROM `sprint3-analytics-v-correa.sprint3_bronze.american_users_raw`
	UNION ALL
	SELECT 
		id AS user_id, 
		name,
		surname,
		phone,
		email,
		birth_date,
		country,
		city,
		postal_code,
		address,
		'Europe' AS origin 
	FROM `sprint3-analytics-v-correa.sprint3_bronze.european_users_raw`;

-- Ejercicio 4: crear companies_clean y credit_cards_clean
	-- companies_clean
	CREATE OR REPLACE TABLE `sprint3-analytics-v-correa.sprint3_silver.companies_clean` AS
	SELECT *
	FROM 
		`sprint3-analytics-v-correa.sprint3_bronze.companies_raw`;

	-- credit_cards_clean
	CREATE OR REPLACE TABLE `sprint3-analytics-v-correa.sprint3_silver.credit_cards_clean` AS
	SELECT *
		id AS credit_card_id,
		user_id,
		iban,
		pan,
		pin,
		cvv,
		track1,
		track2,
		expiring_date
	FROM 
		`sprint3-analytics-v-correa.sprint3_bronze.credit_cards_raw`;

-- NIVEL 3
-- Ejercicio 1: Vista de marketing
	-- Creamos la vista según lo requerimientos
	CREATE OR REPLACE VIEW `sprint3-analytics-v-correa.sprint3_gold.v_marketing_kpis` AS
	SELECT 
		c.company_name AS empresa,
		c.phone AS telefono,
		c.country AS pais,
		ROUND(AVG(t.amount),2) AS media_compra,
		CASE 
			WHEN AVG(t.amount) > 260 THEN 'Premium' 
			ELSE 'Standard' 
		END AS client_tier
	FROM `sprint3-analytics-v-correa.sprint3_silver.transactions_clean` AS t
	JOIN `sprint3-analytics-v-correa.sprint3_silver.companies_clean` AS c
		ON t.business_id = c.company_id
	WHERE t.declined = 0
	GROUP BY c.company_name, c.phone, c.country;

	-- Realizamos un select con el orden solicitado
	SELECT * 
	FROM `sprint3-analytics-v-correa.sprint3_gold.v_marketing_kpis`
	ORDER BY 
		client_tier ASC,
		media_compra DESC;
		
-- Ejercicio 2: Ranking de Productos
	CREATE OR REPLACE TABLE `sprint3-analytics-v-correa.sprint3_gold.product_sales_ranking` AS
	-- Aplanamos el campo products_id de transactions_clean
	WITH exploded_transactions AS (
	  SELECT 
		SAFE_CAST(single_product_id AS INT64) AS product_id
	  FROM 
		`sprint3-analytics-v-correa.sprint3_silver.transactions_clean`,
		UNNEST(SPLIT(product_ids, ',')) AS single_product_id 
	)
	SELECT
	  p.product_id,
	  p.name,
	  p.price,
	  p.colour,
	  COUNT(t.product_id) AS total_sold
	FROM 
	  `sprint3-analytics-v-correa.sprint3_silver.products_clean` AS p
	LEFT JOIN 
	  exploded_transactions AS t 
	  ON p.product_id = t.product_id
	GROUP BY 
	  p.product_id, p.name, p.price, p.colour
	ORDER BY 
	  total_sold DESC;

-- Ejercicio 3
	SELECT *
	FROM `sprint3-analytics-v-correa.sprint3_gold.product_sales_ranking`;







