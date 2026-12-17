
CREATE DATABASE IF NOT EXISTS social_housing
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;

USE social_housing;

-- Allow LOAD DATA LOCAL INFILE (used in 02_import_data.sql). Needs an admin login such as root.
SET GLOBAL local_infile = 1;
