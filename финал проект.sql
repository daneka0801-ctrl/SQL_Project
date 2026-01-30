create database Customers_transactions;
select * from customers;

SET SQL_SAFE_UPDATES = 0;
UPDATE customers SET Gender = NULL WHERE Gender = "" AND Id_client <> 0;
SET SQL_SAFE_UPDATES = 1;

SET SQL_SAFE_UPDATES = 0;
UPDATE customers SET Age = NULL WHERE Age = "" AND Id_client <> 0;
SET SQL_SAFE_UPDATES = 1;

alter table customers modify Age int null;

create table transactions
(date_new date,
Id_check int,
ID_client int,
Count_products decimal(10,3),
Sum_payment decimal(10,2));

select * from transactions;

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\transactions_info.xlsx.csv"
INTO TABLE transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
ignore 1 rows; 

SHOW VARIABLES LIKE 'secure_file_priv';

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\transactions_info.xlsx.csv"
INTO TABLE transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(@date_var, Id_check, ID_client, Count_products, Sum_payment) 
SET date_new = STR_TO_DATE(@date_var, '%d/%m/%Y'); 


#1
WITH monthly_transactions AS (
    SELECT 
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m') AS transaction_month,
        COUNT(ID_check) AS operations_count,
        AVG(Sum_payment) AS avg_check,
        SUM(Sum_payment) AS total_sum
    FROM Transactions
    WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY ID_client, DATE_FORMAT(date_new, '%Y-%m')
),
clients_with_full_history AS (
    SELECT ID_client
    FROM monthly_transactions
    GROUP BY ID_client
    HAVING COUNT(DISTINCT transaction_month) = 12  
)
SELECT 
    ch.ID_client,
    AVG(mt.avg_check) AS avg_check_over_period,  
    SUM(mt.total_sum) / 12 AS avg_monthly_payment, 
    SUM(mt.operations_count) AS total_operations 
FROM clients_with_full_history ch
JOIN monthly_transactions mt ON ch.ID_client = mt.ID_client
GROUP BY ch.ID_client;


#2 
WITH monthly_stats AS (
    SELECT 
        DATE_FORMAT(t.date_new, '%Y-%m') AS month,    
        COUNT(DISTINCT t.ID_client) AS clients_count,
        COUNT(t.Id_check) AS operations_count,        
        SUM(t.Sum_payment) AS total_sum,             
        AVG(t.Sum_payment) AS avg_check         
    FROM Transactions t
    WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY DATE_FORMAT(t.date_new, '%Y-%m')
),
annual_totals AS (
    SELECT 
        SUM(operations_count) AS total_operations_year,   
        SUM(total_sum) AS total_sum_year                 
    FROM monthly_stats
),
gender_distribution AS (
    SELECT
        DATE_FORMAT(t.date_new, '%Y-%m') AS month,
        SUM(CASE WHEN c.Gender = 'M' THEN t.Sum_payment ELSE 0 END) AS male_spent,
        SUM(CASE WHEN c.Gender = 'F' THEN t.Sum_payment ELSE 0 END) AS female_spent,
        SUM(CASE WHEN c.Gender IS NULL THEN t.Sum_payment ELSE 0 END) AS na_spent,
        COUNT(DISTINCT CASE WHEN c.Gender = 'M' THEN t.ID_client ELSE NULL END) AS male_count,
        COUNT(DISTINCT CASE WHEN c.Gender = 'F' THEN t.ID_client ELSE NULL END) AS female_count,
        COUNT(DISTINCT CASE WHEN c.Gender IS NULL THEN t.ID_client ELSE NULL END) AS na_count
    FROM Transactions t
    JOIN Customers c ON t.ID_client = c.ID_client
    WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY DATE_FORMAT(t.date_new, '%Y-%m')
)
SELECT 
    ms.month,
    ms.avg_check AS average_check_per_month,                
    ms.operations_count AS avg_operations_per_month,         
    ms.clients_count AS avg_clients_per_month,               
    ms.operations_count / at.total_operations_year AS operation_share_per_month, 
    ms.total_sum / at.total_sum_year AS sum_share_per_month, 
    gd.male_spent / ms.total_sum * 100 AS male_share,       
    gd.female_spent / ms.total_sum * 100 AS female_share,  
    gd.na_spent / ms.total_sum * 100 AS na_share,            
    gd.male_count / ms.clients_count * 100 AS male_count_share, 
    gd.female_count / ms.clients_count * 100 AS female_count_share, 
    gd.na_count / ms.clients_count * 100 AS na_count_share  
FROM 
    monthly_stats ms
    CROSS JOIN annual_totals at
    JOIN gender_distribution gd ON ms.month = gd.month
ORDER BY ms.month;


#3
WITH age_groups AS (
    SELECT ID_client,
           CASE 
               WHEN AGE BETWEEN 0 AND 9 THEN '0-9'
               WHEN AGE BETWEEN 10 AND 19 THEN '10-19'
               WHEN AGE BETWEEN 20 AND 29 THEN '20-29'
               WHEN AGE BETWEEN 30 AND 39 THEN '30-39'
               WHEN AGE BETWEEN 40 AND 49 THEN '40-49'
               WHEN AGE BETWEEN 50 AND 59 THEN '50-59'
               WHEN AGE BETWEEN 60 AND 69 THEN '60-69'
               WHEN AGE BETWEEN 70 AND 79 THEN '70-79'
               ELSE 'Unknown'
           END AS age_group
    FROM Customers
)
SELECT age_group, 
       COUNT(t.ID_check) AS operations_count, 
       SUM(t.Sum_payment) AS total_sum,
       AVG(Sum_payment) AS avg_payment_per_quarter,
       (COUNT(ID_check) * 100) / (SELECT COUNT(ID_check) FROM Transactions WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01') AS percentage
FROM Transactions t
JOIN age_groups a ON t.ID_client = a.ID_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY age_group;







