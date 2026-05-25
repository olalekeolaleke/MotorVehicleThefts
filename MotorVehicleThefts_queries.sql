
-- =============================================
-- Project  : Motor Vehicle Thefts Analysis
-- Author   : Olaleke Sangogade
-- Date     : May 2026
-- Description: Exploratory Data Analysis queries
-- =============================================



-- =================================================================

---  Step 1 → Choose & download a dataset

-- ================================================================

-- Create a dedicated database
CREATE DATABASE PortfolioProject;
GO

USE PortfolioProject;
GO

-----   CREATE TABLE + BULK INSERT  

-- Table 1: locations
CREATE TABLE locations (
    location_id INT          PRIMARY KEY,
    region      NVARCHAR(100),
    country     NVARCHAR(100),
    population  NVARCHAR(20),  -- has commas e.g. "201,500"
    density     DECIMAL(10,2)
);
GO

-- Table 2: make_details
CREATE TABLE make_details (
    make_id   INT           PRIMARY KEY,
    make_name NVARCHAR(100),
    make_type NVARCHAR(50)
);
GO

-- Table 3: stolen_vehicles
CREATE TABLE stolen_vehicles (
    vehicle_id   INT           PRIMARY KEY,
    vehicle_type NVARCHAR(50),
    make_id      INT           FOREIGN KEY REFERENCES make_details(make_id),
    model_year   INT,
    vehicle_desc NVARCHAR(255),
    color        NVARCHAR(50),
    date_stolen  NVARCHAR(20), -- will convert after import
    location_id  INT           FOREIGN KEY REFERENCES locations(location_id)
);
GO


-- Use BULK INSERT or SQL Server Import Wizard to load data from CSV files into the tables.

-- Import locations
BULK INSERT locations
FROM '/var/opt/mssql/locations.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n', TABLOCK);
GO

-- Import make_details
BULK INSERT make_details
FROM '/var/opt/mssql/make_details.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n', TABLOCK);
GO

-- Import stolen_vehicles
BULK INSERT stolen_vehicles
FROM '/var/opt/mssql/stolen_vehicles.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n', TABLOCK);
GO


-- Convert date_stolen to proper DATE format

ALTER TABLE stolen_vehicles ADD date_stolen_fixed DATE;
GO

UPDATE stolen_vehicles
SET date_stolen_fixed = TRY_PARSE(date_stolen AS DATE USING 'en-US');
GO

-- Check for NULLs
SELECT COUNT(*) AS NullDates FROM stolen_vehicles WHERE date_stolen_fixed IS NULL;
GO

-- If 0 NULLs, drop old and rename
ALTER TABLE stolen_vehicles DROP COLUMN date_stolen;
GO

EXEC sp_rename 'stolen_vehicles.date_stolen_fixed', 'date_stolen', 'COLUMN';
GO


--- Verify everything

SELECT COUNT(*) AS locations_count    FROM locations;       -- 16
SELECT COUNT(*) AS make_details_count FROM make_details;    -- 138
SELECT COUNT(*) AS vehicles_count     FROM stolen_vehicles; -- 4,553

-- View sample data

select * from stolen_vehicles;
select * from make_details;
select * from locations;
SELECT TOP 5 * FROM stolen_vehicles;
GO


---- COMMENT Fix it — clean the carriage returns in make details

UPDATE make_details
SET make_type = REPLACE(make_type, CHAR(13), '')
WHERE make_type LIKE '%' + CHAR(13) + '%';
GO

--- Verify the fix

SELECT DISTINCT make_type FROM make_details;
GO


--- Delete the NULL rows in stolen_vehicles

DELETE FROM stolen_vehicles
WHERE 
    vehicle_type IS NULL OR
    make_id IS NULL OR
    model_year IS NULL OR
    vehicle_desc IS NULL OR
    color IS NULL OR
    date_stolen IS NULL OR
    location_id IS NULL;


--- Verify the fix

-- Check total rows remaining
SELECT COUNT(*) AS remaining_rows FROM stolen_vehicles;

-- Confirm no NULLs left
SELECT 
    SUM(CASE WHEN vehicle_type IS NULL THEN 1 ELSE 0 END) AS null_vehicle_type,
    SUM(CASE WHEN make_id IS NULL THEN 1 ELSE 0 END) AS null_make_id,
    SUM(CASE WHEN model_year IS NULL THEN 1 ELSE 0 END) AS null_model_year,
    SUM(CASE WHEN vehicle_desc IS NULL THEN 1 ELSE 0 END) AS null_vehicle_desc,
    SUM(CASE WHEN color IS NULL THEN 1 ELSE 0 END) AS null_color,
    SUM(CASE WHEN date_stolen IS NULL THEN 1 ELSE 0 END) AS null_date_stolen,
    SUM(CASE WHEN location_id IS NULL THEN 1 ELSE 0 END) AS null_location_id
FROM stolen_vehicles;


-- COMMENT: The data is now clean and ready for analysis. We have successfully imported the datasets, fixed formatting issues, and removed any rows with NULL values. We can now proceed to exploratory data analysis to uncover insights about motor vehicle thefts.

 -- =================================================================

---    Step 2 → Exploratory Data Analysis (EDA)

-- =================================================================


--- 1. How many vehicles were stolen overall?
SELECT COUNT(*) AS total_stolen_vehicles
FROM stolen_vehicles;
GO

--- 2. What are the most common vehicle types stolen?
SELECT vehicle_type, COUNT(*) AS total
FROM stolen_vehicles
GROUP BY vehicle_type
ORDER BY total DESC;
GO

--- 3. What are the top 10 most stolen car makes?
SELECT Top 10 md.make_name, COUNT(*) AS total
FROM stolen_vehicles sv
JOIN make_details md ON sv.make_id = md.make_id
GROUP BY md.make_name
ORDER BY total DESC;
GO


--- 4. Which region has the most thefts?   
SELECT l.region, COUNT(*) AS total_stolen
FROM stolen_vehicles sv
JOIN locations l ON sv.location_id = l.location_id
GROUP BY l.region
ORDER BY total_stolen DESC;
GO


--- 5. Which year were most stolen vehicles made?
SELECT model_year, COUNT(*) AS total
FROM stolen_vehicles
GROUP BY model_year
ORDER BY total DESC;
GO


--- 6. What are the most common colours of stolen vehicles?
SELECT color, COUNT(*) AS total
FROM stolen_vehicles
GROUP BY color
ORDER BY total DESC;
GO


--- 7. How many thefts per month?
SELECT 
    Year(date_stolen) AS year,
    MONTH(date_stolen) AS month,
    COUNT(*) AS total
FROM stolen_vehicles
GROUP BY Year(date_stolen), MONTH(date_stolen)
ORDER BY year, month;
GO


--- 8. Luxury vs Standard makes — which gets stolen more?
SELECT md.make_type, COUNT(*) AS total
FROM stolen_vehicles sv
JOIN make_details md ON sv.make_id = md.make_id
GROUP BY md.make_type
ORDER BY total DESC;
GO

-- COMMENT: The exploratory data analysis has provided us with a good understanding of the dataset and revealed some interesting patterns, such as the most commonly stolen vehicle types, makes, regions, and colors. We can now use window functions to dive deeper into the data and uncover more insights.


-- ==================================================================

---   Step 3 → Window Functions 

-- ==================================================================


--- 1. Rank the most stolen vehicle types

SELECT 
    vehicle_type, 
    COUNT(*) AS total,
    RANK() OVER (ORDER BY COUNT(*) DESC) AS rank
FROM stolen_vehicles
GROUP BY vehicle_type
ORDER BY total DESC;
GO


--- 2. Rank stolen vehicles within each region

SELECT 
    l.region,
    md.make_name,
    COUNT(*) AS total_stolen,
    RANK() OVER (PARTITION BY l.region ORDER BY COUNT(*) DESC) AS rank_in_region
FROM stolen_vehicles sv
JOIN locations l ON sv.location_id = l.location_id
JOIN make_details md ON sv.make_id = md.make_id
GROUP BY l.region, md.make_name;
GO


--- 3. Running total of thefts over time

SELECT 
    date_stolen,
    COUNT(*) AS daily_thefts,
    SUM(COUNT(*)) OVER (ORDER BY date_stolen) AS running_total
FROM stolen_vehicles
GROUP BY date_stolen
ORDER BY date_stolen;
GO


--- 4. Compare each region's thefts to the overall average

SELECT 
    l.region,
    COUNT(*) AS total_stolen,
    AVG(COUNT(*)) OVER () AS overall_avg
FROM stolen_vehicles sv
JOIN locations l ON sv.location_id = l.location_id
GROUP BY l.region
ORDER BY total_stolen DESC;
GO


--- 5. Month over month theft change

SELECT 
    YEAR(date_stolen) AS year,
    MONTH(date_stolen) AS month,
    COUNT(*) AS total_stolen,
    LAG(COUNT(*)) OVER (ORDER BY YEAR(date_stolen), MONTH(date_stolen)) AS previous_month,
    COUNT(*) - LAG(COUNT(*)) OVER (ORDER BY YEAR(date_stolen), MONTH(date_stolen)) AS month_change
FROM stolen_vehicles
GROUP BY YEAR(date_stolen), MONTH(date_stolen)
ORDER BY year, month;
GO


--- 6. Top 3 most stolen makes per region

SELECT * FROM (
    SELECT 
        l.region,
        md.make_name,
        COUNT(*) AS total_stolen,
        RANK() OVER (PARTITION BY l.region ORDER BY COUNT(*) DESC) AS rank
    FROM stolen_vehicles sv
    JOIN locations l ON sv.location_id = l.location_id
    JOIN make_details md ON sv.make_id = md.make_id
    GROUP BY l.region, md.make_name
) ranked
WHERE rank <= 3
ORDER BY region, rank;
GO


--- COMMENT: The window functions have provided deeper insights into the data, allowing us to rank and compare thefts across different dimensions such as vehicle type, region, and time. We can now proceed to create stored procedures and views for commonly used queries.




-- ==================================================================

---   Step 4 → Stored Procedures & Views

-- ==================================================================


--- 1. View — Full theft details in one place

CREATE VIEW vw_theft_details AS
SELECT 
    sv.vehicle_id,
    sv.vehicle_type,
    sv.model_year,
    sv.vehicle_desc,
    sv.color,
    sv.date_stolen,
    md.make_name,
    md.make_type,
    l.region,
    l.country
FROM stolen_vehicles sv
JOIN make_details md ON sv.make_id = md.make_id
JOIN locations l ON sv.location_id = l.location_id;
GO

-- Call it anytime like this
SELECT * FROM vw_theft_details;


--- 2. View — Theft summary by region

CREATE VIEW vw_region_summary AS
SELECT 
    l.region,
    l.country,
    COUNT(*) AS total_stolen,
    COUNT(DISTINCT sv.vehicle_type) AS unique_vehicle_types,
    MIN(sv.date_stolen) AS first_theft,
    MAX(sv.date_stolen) AS last_theft
FROM stolen_vehicles sv
JOIN locations l ON sv.location_id = l.location_id
GROUP BY l.region, l.country;
GO

-- Call it anytime like this
SELECT * FROM vw_region_summary;


--- 3. View — Luxury vs Standard theft comparison

CREATE VIEW vw_make_type_summary AS
SELECT 
    md.make_type,
    COUNT(*) AS total_stolen,
    COUNT(DISTINCT md.make_name) AS unique_makes,
    COUNT(DISTINCT sv.vehicle_type) AS unique_vehicle_types
FROM stolen_vehicles sv
JOIN make_details md ON sv.make_id = md.make_id
GROUP BY md.make_type;
GO

-- Call it anytime like this
SELECT * FROM vw_make_type_summary;


--- 4. Stored Procedure — Get thefts by region

CREATE PROCEDURE sp_thefts_by_region
    @region NVARCHAR(100)
AS
BEGIN
    SELECT 
        sv.vehicle_type,
        md.make_name,
        sv.model_year,
        sv.color,
        sv.date_stolen
    FROM stolen_vehicles sv
    JOIN make_details md ON sv.make_id = md.make_id
    JOIN locations l ON sv.location_id = l.location_id
    WHERE l.region = @region
    ORDER BY sv.date_stolen DESC;
END;
GO

-- Call it like this
EXEC sp_thefts_by_region @region = 'Auckland';


--- 5. Stored Procedure — et thefts by make type (Luxury or Standard)

CREATE PROCEDURE sp_thefts_by_make_type
    @make_type NVARCHAR(50)
AS
BEGIN
    SELECT 
        md.make_name,
        sv.vehicle_type,
        sv.model_year,
        sv.color,
        sv.date_stolen,
        l.region
    FROM stolen_vehicles sv
    JOIN make_details md ON sv.make_id = md.make_id
    JOIN locations l ON sv.location_id = l.location_id
    WHERE md.make_type = @make_type
    ORDER BY sv.date_stolen DESC;
END;
GO

-- Call it like this
EXEC sp_thefts_by_make_type @make_type = 'Luxury';


--- 6. Stored Procedure — Get top stolen vehicles by year

CREATE PROCEDURE sp_top_stolen_by_year
    @year INT,
    @top INT = 10  -- default to top 10
AS
BEGIN
    SELECT TOP (@top)
        md.make_name,
        sv.vehicle_type,
        sv.color,
        COUNT(*) AS total_stolen
    FROM stolen_vehicles sv
    JOIN make_details md ON sv.make_id = md.make_id
    WHERE YEAR(sv.date_stolen) = @year
    GROUP BY md.make_name, sv.vehicle_type, sv.color
    ORDER BY total_stolen DESC;
END;
GO

-- Call it like this
EXEC sp_top_stolen_by_year @year = 2022, @top = 5;



--- COMMENT: The views and stored procedures we created allow for easy access to commonly requested information about motor vehicle thefts. They can be reused and parameterized to answer specific questions without having to rewrite complex queries each time. This will be very useful for anyone analyzing the data in the future.