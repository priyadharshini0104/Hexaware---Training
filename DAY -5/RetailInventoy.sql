CREATE DATABASE RetailInventoryDB;
GO
USE RetailInventoryDB;
GO

CREATE TABLE Suppliers (
    SupplierId INT IDENTITY(1,1) PRIMARY KEY,
    SupplierName VARCHAR(100) NOT NULL,
    SupplierPhone VARCHAR(15) UNIQUE NOT NULL
);

CREATE TABLE Categories (
    CategoryId INT IDENTITY(1,1) PRIMARY KEY,
    CategoryName VARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE Warehouses (
    WarehouseId INT IDENTITY(1,1) PRIMARY KEY,
    WarehouseName VARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE Products (
    ProductId INT IDENTITY(1,1) PRIMARY KEY,
    SKU VARCHAR(20) UNIQUE NOT NULL,
    ProductName VARCHAR(100) NOT NULL,
    CategoryId INT NOT NULL FOREIGN KEY REFERENCES Categories(CategoryId) ON DELETE NO ACTION,
    SupplierId INT NOT NULL FOREIGN KEY REFERENCES Suppliers(SupplierId) ON UPDATE CASCADE,
    ReorderLevel INT NOT NULL DEFAULT 10 CHECK (ReorderLevel >= 0)
);

CREATE TABLE Inventory (
    InventoryId INT IDENTITY(1,1) PRIMARY KEY,
    ProductId INT NOT NULL FOREIGN KEY REFERENCES Products(ProductId) ON DELETE CASCADE,
    WarehouseId INT NOT NULL FOREIGN KEY REFERENCES Warehouses(WarehouseId) ON DELETE CASCADE,
    Quantity INT NOT NULL DEFAULT 0 CHECK (Quantity >= 0),
    CONSTRAINT UQ_Prod_Wh UNIQUE (ProductId, WarehouseId)
);

CREATE SEQUENCE dbo.PO_Number_Seq
    AS INT
    START WITH 5001
    INCREMENT BY 1;
GO

SELECT NEXT VALUE FOR dbo.PO_Number_Seq AS NextPONumber;
GO

INSERT INTO Suppliers (SupplierName, SupplierPhone) VALUES
('Alpha Traders','9000000001'),('Beta Corp','9000000002'),('Gamma Goods','9000000003'),
('Delta Supply','9000000004'),('Epsilon Ltd','9000000005'),('Zeta Wholesale','9000000006'),
('Eta Imports','9000000007'),('Theta Mart','9000000008'),('Iota Distributors','9000000009'),
('Kappa Enterprises','9000000010');

INSERT INTO Categories (CategoryName) VALUES
('Electronics'),('Groceries'),('Apparel'),('Stationery'),('Furniture'),
('Footwear'),('Cosmetics'),('Toys'),('Hardware'),('Kitchenware');

INSERT INTO Warehouses (WarehouseName) VALUES
('Chennai-WH1'),('Salem-WH2'),('Coimbatore-WH3'),('Madurai-WH4'),('Trichy-WH5'),
('Erode-WH6'),('Vellore-WH7'),('Tirunelveli-WH8'),('Thanjavur-WH9'),('Hosur-WH10');

INSERT INTO Products (SKU, ProductName, CategoryId, SupplierId, ReorderLevel) VALUES
('SKU01','Laptop',1,1,5),('SKU02','Rice Bag',2,2,20),('SKU03','T-Shirt',3,3,15),
('SKU04','Notebook',4,4,30),('SKU05','Office Chair',5,5,5),('SKU06','Sneakers',6,6,10),
('SKU07','Face Cream',7,7,12),('SKU08','RC Car',8,8,8),('SKU09','Drill Machine',9,9,4),
('SKU10','Steel Bottle',10,10,25);

INSERT INTO Inventory (ProductId, WarehouseId, Quantity) VALUES
(1,1,50),(2,2,100),(3,3,80),(4,4,200),(5,5,15),
(6,6,40),(7,7,60),(8,8,25),(9,9,18),(10,10,90);
GO

BEGIN TRY
    INSERT INTO Products (SKU, ProductName, CategoryId, SupplierId, ReorderLevel) VALUES ('SKU01','Tablet',1,1,5);
END TRY
BEGIN CATCH
    SELECT '1. Duplicate Key Error: ' + ERROR_MESSAGE() AS ErrorResult;
END CATCH;

BEGIN TRY
    INSERT INTO Products (SKU, ProductName, CategoryId, SupplierId, ReorderLevel) VALUES ('SKU99','Mouse',999,1,5);
END TRY
BEGIN CATCH
    SELECT '2. Missing Parent FK Error: ' + ERROR_MESSAGE() AS ErrorResult;
END CATCH;

BEGIN TRY
    INSERT INTO Inventory (ProductId, WarehouseId, Quantity) VALUES (1,2,-10);
END TRY
BEGIN CATCH
    SELECT '3. Negative Quantity Check Error: ' + ERROR_MESSAGE() AS ErrorResult;
END CATCH;

BEGIN TRY
    INSERT INTO Products (SKU, ProductName, CategoryId, SupplierId, ReorderLevel) VALUES ('SKU88',NULL,1,1,5);
END TRY
BEGIN CATCH
    SELECT '4. Mandatory NULL Error: ' + ERROR_MESSAGE() AS ErrorResult;
END CATCH;
GO

CREATE TABLE SupplierFeed (
    ProductId INT,
    WarehouseId INT,
    IncomingQty INT
);

INSERT INTO SupplierFeed VALUES (1, 1, 20), (2, 1, 35);

MERGE INTO Inventory AS T
USING SupplierFeed AS S
ON T.ProductId = S.ProductId AND T.WarehouseId = S.WarehouseId
WHEN MATCHED THEN
    UPDATE SET T.Quantity = T.Quantity + S.IncomingQty
WHEN NOT MATCHED THEN
    INSERT (ProductId, WarehouseId, Quantity) VALUES (S.ProductId, S.WarehouseId, S.IncomingQty)
OUTPUT $action AS ActionTaken, inserted.ProductId, inserted.WarehouseId, deleted.Quantity AS OldQty, inserted.Quantity AS NewQty;
GO