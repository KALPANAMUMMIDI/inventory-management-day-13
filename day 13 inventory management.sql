--creating database
create database Inventory_management_system;


--using database
use Inventory_management_system;


--creating Categories table
create table Categories (
CategoryID int primary key,
CategoryName varchar(100)
);


--inserting values into Categories table
insert into  Categories values (101,'Phones');
insert into Categories values (102,'Laptops');
insert into Categories values (103,'Headphones');
insert into Categories values (104,'Smart Watches');
select * from Categories;


--creating Products table
create table Products (
ProductID int primary key,
ProductName varchar(100),
CategoryID int,
Price decimal(10,2),
StockQuantity int,
foreign key (CategoryID) references Categories(CategoryID)
);


--inserting values into Products table
insert into  Products values (10101,'Moto g64',101,25000,10 );
insert into  Products values (10102,'realme',101,20000,20 );
insert into  Products values (10106,'noise',104,5000,30 );
insert into  Products values (10104,'dell',102,75000,10 );
insert into  Products values (10105,'asus vivobook',102,50000,10 );

select * from Products;

--creating Customers table
create table Customers (
CustomerID int primary key,
CustomerName varchar(100),
Email varchar(100),
Phone varchar(15)
);
--inserting values into Customers table
insert into Customers values (10,'Naveena','naveena@gmail.com',2937620183);
insert into Customers values (20,'grace','grace@gmail.com',2937620953);
insert into Customers values (40,'jemima','jemima@gmail.com',2937620999);
insert into Customers values (50,'tekla','tekla@gmail.com',2937620888);
insert into Customers values (30,'mary','mary@gmail.com',2937620444);

--creating Orders table
create table Orders (
OrderID int primary key,
CustomerID int,
OrderDate date,
TotalAmount decimal(10,2),
foreign key (CustomerID) references Customers(CustomerID)
);
--inserting values into Orders tables
insert into Orders values (111,10,getdate(),50000)
insert into Orders values (222,40,getdate(),75000)
insert into Orders values (333,30,getdate(),25000)


--creating orderdetailstable
create table OrderDetails (
OrderDetailID int primary key,
OrderID int,
ProductID int,
Quantity int,
UnitPrice decimal(10,2),
foreign key (OrderID) references Orders(OrderID),
foreign key (ProductID) references Products(ProductID)
);
--inserting values into Orderdetails
insert into OrderDetails values (11111,111,10103,1,5000);
insert into OrderDetails values (22222,222,10104,1,75000);
insert into OrderDetails values (33333,333,10101,1,25000);

--selecting tables to view
select * from Categories;
select * from Products;
select * from Customers;
select * from Orders;
select * from OrderDetails;

--for viewing totalsales per product category
SELECT 
    c.CategoryName,
    SUM(od.Quantity * od.UnitPrice) AS TotalSales
FROM 
    OrderDetails od
    JOIN Products p ON od.ProductID = p.ProductID
    JOIN Categories c ON p.CategoryID = c.CategoryID
GROUP BY 
    c.CategoryName
ORDER BY 
    TotalSales DESC;
  


--  check low-stock items to initiate restocking.
SELECT 
    ProductName,
    StockQuantity
FROM 
    Products
WHERE 
    StockQuantity < 10
ORDER BY 
    StockQuantity ASC;


--to fetch order details with customer information for issue resolution.
SELECT 
    o.OrderID,
    o.OrderDate,
    c.CustomerName,
    c.Email,
    c.Phone,
    p.ProductName,
    od.Quantity,
    od.UnitPrice
FROM 
    Orders o
    JOIN Customers c ON o.CustomerID = c.CustomerID
    JOIN OrderDetails od ON o.OrderID = od.OrderID
    JOIN Products p ON od.ProductID = p.ProductID
WHERE 
    o.OrderID = 111 ;  -- Replace with actual OrderID when querying


--customer order history(multi table join)
select c.CustomerName,o.OrderDate,p.ProductName,od.Quantity
from Customers c
inner join Orders o on c.CustomerID = o.CustomerID
inner join OrderDetails od on o.OrderID = od.OrderID
inner join Products p on od.ProductID = p.ProductID;


--creating a function
create function GetDiscountedPrice(@price decimal(10,2),@discount decimal(5,2))
returns decimal(10,2)
as
begin
return @price * (1 - @discount/100);
end

select dbo.GetDiscountedPrice(1000,10) as DiscountedPrice;

--creating get product by category
create function GetProductByCategory(@CategoryID int)
returns table
as
return
(select  ProductName, Price, ProductID, StockQuantity
from Products
where CategoryID = @CategoryID);

select * from dbo.GetProductByCategory(101) as Category;

-- Create a procedure with transaction for Check stock ? Deduct stock ? Create order ? Add details ? Commit.
--If stock is low, rollback and notify user.
CREATE PROCEDURE dbo.PlaceOrderWithStockCheck
    @CustomerID INT,
    @ProductID INT,
    @Quantity INT
AS
BEGIN
    DECLARE @Stock INT;
    DECLARE @Price DECIMAL(10,2);
    DECLARE @TotalAmount DECIMAL(10,2);
    DECLARE @OrderID INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1. Check stock and price
        SELECT @Stock = StockQuantity, @Price = Price
        FROM Products
        WHERE ProductID = @ProductID;

        IF @Stock IS NULL
        BEGIN
            RAISERROR('Product not found.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        IF @Stock < @Quantity
        BEGIN
            RAISERROR('Not enough stock available.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- 2. Deduct stock
        UPDATE Products
        SET StockQuantity = StockQuantity - @Quantity
        WHERE ProductID = @ProductID;

        -- 3. Calculate total amount
        SET @TotalAmount = @Price * @Quantity;

        -- 4. Insert into Orders
        INSERT INTO Orders (CustomerID, OrderDate, TotalAmount)
        VALUES (@CustomerID, GETDATE(), @TotalAmount);

        -- 5. Get newly created OrderID
        SET @OrderID = SCOPE_IDENTITY();

        -- 6. Insert into OrderDetails
        INSERT INTO OrderDetails (OrderID, ProductID, Quantity, UnitPrice)
        VALUES (@OrderID, @ProductID, @Quantity, @Price);

        -- 7. Commit if all is well
        COMMIT TRANSACTION;
        PRINT 'Order placed successfully.';
    END TRY
    BEGIN CATCH
        -- 8. Rollback and show error
        ROLLBACK TRANSACTION;
        PRINT 'Order failed: ' + ERROR_MESSAGE();
    END CATCH
END;

EXEC dbo.PlaceOrderWithStockCheck 
    @CustomerID = 10, 
    @ProductID = 10101, 
    @Quantity = 1;