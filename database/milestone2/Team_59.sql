-- Student 4: Ibrahim elsaid
CREATE DATABASE LocalDeliveryMarketplace_Team_59;
GO
USE LocalDeliveryMarketplace_Team_59;
GO
-- Student 4: Ibrahim elsaid
CREATE PROCEDURE createAllTables
AS
BEGIN
    CREATE TABLE Zone (
        zone_id       INT IDENTITY(1,1) PRIMARY KEY,
        zone_name     VARCHAR(50)   NOT NULL,
        delivery_fee  DECIMAL(10,2) NOT NULL,
        CONSTRAINT UQ_Zone_name UNIQUE (zone_name),
        CONSTRAINT CHK_Zone_fee CHECK (delivery_fee >= 0)
    );

    CREATE TABLE Users (
        user_id        INT IDENTITY(1,1) PRIMARY KEY,
        first_name     VARCHAR(30)  NOT NULL,
        middle_name    VARCHAR(30)  NULL,
        last_name      VARCHAR(30)  NOT NULL,
        username       VARCHAR(30)  NOT NULL,
        password       VARCHAR(30)  NOT NULL,
        email          VARCHAR(100) NOT NULL,
        dob            DATE         NULL,
        account_status VARCHAR(20)  NOT NULL DEFAULT 'Active',
        CONSTRAINT UQ_Users_username UNIQUE (username),
        CONSTRAINT UQ_Users_email UNIQUE (email),
        CONSTRAINT CHK_Users_status CHECK (account_status IN ('Active', 'Blacklisted'))
    );

    CREATE TABLE User_Phone (
        user_id INT      NOT NULL,
        phone   CHAR(11) NOT NULL,
        CONSTRAINT PK_User_Phone PRIMARY KEY (user_id, phone),
        CONSTRAINT FK_User_Phone_Users FOREIGN KEY (user_id) REFERENCES Users(user_id)
    );

    CREATE TABLE Admin (
        admin_id INT         NOT NULL PRIMARY KEY,
        role     VARCHAR(20) NOT NULL DEFAULT 'Super Admin',
        zone_id  INT         NULL,
        CONSTRAINT FK_Admin_Users FOREIGN KEY (admin_id) REFERENCES Users(user_id),
        CONSTRAINT FK_Admin_Zone FOREIGN KEY (zone_id) REFERENCES Zone(zone_id),
        CONSTRAINT CHK_Admin_role CHECK (role IN ('Super Admin', 'Zone Admin'))
    );

    CREATE TABLE Partner (
        partner_id INT NOT NULL PRIMARY KEY,
        CONSTRAINT FK_Partner_Users FOREIGN KEY (partner_id) REFERENCES Users(user_id)
    );

    CREATE TABLE Rider (
        rider_id     INT         NOT NULL PRIMARY KEY,
        vehicle_type VARCHAR(30) NOT NULL,
        plate_no     VARCHAR(15) NOT NULL,
        license_no   VARCHAR(20) NOT NULL,
        is_available BIT         NOT NULL DEFAULT 1,
        zone_id      INT         NOT NULL,
        CONSTRAINT UQ_Rider_plate UNIQUE (plate_no),
        CONSTRAINT UQ_Rider_license UNIQUE (license_no),
        CONSTRAINT FK_Rider_Users FOREIGN KEY (rider_id) REFERENCES Users(user_id),
        CONSTRAINT FK_Rider_Zone FOREIGN KEY (zone_id) REFERENCES Zone(zone_id)
    );

    CREATE TABLE Customer (
        customer_id    INT           NOT NULL PRIMARY KEY,
        wallet_balance DECIMAL(10,2) NOT NULL DEFAULT 0,
        CONSTRAINT FK_Customer_Users FOREIGN KEY (customer_id) REFERENCES Users(user_id),
        CONSTRAINT CHK_Customer_wallet CHECK (wallet_balance >= 0)
    );

    CREATE TABLE Address (
        address_id  INT IDENTITY(1,1) PRIMARY KEY,
        description VARCHAR(150) NOT NULL,
        is_active   BIT          NOT NULL DEFAULT 1,
        customer_id INT          NOT NULL,
        zone_id     INT          NOT NULL,
        CONSTRAINT FK_Address_Customer FOREIGN KEY (customer_id) REFERENCES Customer(customer_id),
        CONSTRAINT FK_Address_Zone FOREIGN KEY (zone_id) REFERENCES Zone(zone_id)
    );

    CREATE TABLE Card (
        card_id          INT IDENTITY(1,1) PRIMARY KEY,
        card_no          CHAR(16)     NOT NULL,
        card_holder_name VARCHAR(100) NOT NULL,
        expiration_date  DATE         NOT NULL,
        customer_id      INT          NOT NULL,
        CONSTRAINT UQ_Card_customer_no UNIQUE (customer_id, card_no),
        CONSTRAINT FK_Card_Customer FOREIGN KEY (customer_id) REFERENCES Customer(customer_id)
    );

    CREATE TABLE Business (
        business_id            INT IDENTITY(1,1) PRIMARY KEY,
        name                   VARCHAR(100) NOT NULL,
        description            VARCHAR(255) NULL,
        link_website           VARCHAR(255) NULL,
        opening_hour           TIME         NOT NULL,
        closing_hour           TIME         NOT NULL,
        expected_delivery_time INT          NOT NULL,
        status                 VARCHAR(20)  NOT NULL DEFAULT 'Pending',
        suspension_reason      VARCHAR(255) NULL,
        partner_id             INT          NOT NULL,
        zone_id                INT          NOT NULL,
        CONSTRAINT UQ_Business_partner UNIQUE (partner_id),
        CONSTRAINT FK_Business_Partner FOREIGN KEY (partner_id) REFERENCES Partner(partner_id),
        CONSTRAINT FK_Business_Zone FOREIGN KEY (zone_id) REFERENCES Zone(zone_id),
        CONSTRAINT CHK_Business_delivery_time CHECK (expected_delivery_time > 0),
        CONSTRAINT CHK_Business_status CHECK (status IN ('Pending', 'Active', 'Suspended', 'Rejected'))
    );

    CREATE TABLE Business_Phone (
        business_id INT      NOT NULL,
        phone       CHAR(11) NOT NULL,
        CONSTRAINT PK_Business_Phone PRIMARY KEY (business_id, phone),
        CONSTRAINT FK_Business_Phone_Business FOREIGN KEY (business_id) REFERENCES Business(business_id)
    );

    CREATE TABLE Restaurant (
        business_id   INT         NOT NULL PRIMARY KEY,
        cuisine_type  VARCHAR(50) NOT NULL,
        food_category VARCHAR(50) NOT NULL,
        CONSTRAINT FK_Restaurant_Business FOREIGN KEY (business_id) REFERENCES Business(business_id)
    );

    CREATE TABLE Pharmacy (
        business_id   INT         NOT NULL PRIMARY KEY,
        pharmacy_type VARCHAR(50) NOT NULL,
        CONSTRAINT FK_Pharmacy_Business FOREIGN KEY (business_id) REFERENCES Business(business_id)
    );

    CREATE TABLE Blacklist (
        customer_id INT          NOT NULL PRIMARY KEY,
        admin_id    INT          NOT NULL,
        reason      VARCHAR(255) NOT NULL,
        CONSTRAINT FK_Blacklist_Customer FOREIGN KEY (customer_id) REFERENCES Customer(customer_id),
        CONSTRAINT FK_Blacklist_Admin FOREIGN KEY (admin_id) REFERENCES Admin(admin_id)
    );

    CREATE TABLE Product (
        product_id      INT IDENTITY(1,1) PRIMARY KEY,
        name            VARCHAR(100)  NOT NULL,
        description     VARCHAR(255)  NULL,
        category        VARCHAR(50)   NOT NULL,
        price           DECIMAL(10,2) NOT NULL,
        discount_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
        is_available    BIT           NOT NULL DEFAULT 1,
        business_id     INT           NOT NULL,
        CONSTRAINT FK_Product_Business FOREIGN KEY (business_id) REFERENCES Business(business_id),
        CONSTRAINT CHK_Product_price CHECK (price > 0),
        CONSTRAINT CHK_Product_discount CHECK (discount_amount >= 0 AND discount_amount <= 0.5 * price)
    );

    CREATE TABLE Favorite_Business (
        customer_id INT NOT NULL,
        business_id INT NOT NULL,
        CONSTRAINT PK_Favorite_Business PRIMARY KEY (customer_id, business_id),
        CONSTRAINT FK_Favorite_Business_Customer FOREIGN KEY (customer_id) REFERENCES Customer(customer_id),
        CONSTRAINT FK_Favorite_Business_Business FOREIGN KEY (business_id) REFERENCES Business(business_id)
    );

    CREATE TABLE Favorite_Product (
        customer_id INT NOT NULL,
        product_id  INT NOT NULL,
        CONSTRAINT PK_Favorite_Product PRIMARY KEY (customer_id, product_id),
        CONSTRAINT FK_Favorite_Product_Customer FOREIGN KEY (customer_id) REFERENCES Customer(customer_id),
        CONSTRAINT FK_Favorite_Product_Product FOREIGN KEY (product_id) REFERENCES Product(product_id)
    );

    CREATE TABLE Voucher (
        voucher_id    INT IDENTITY(1,1) PRIMARY KEY,
        promo_code    VARCHAR(30)   NOT NULL,
        is_percentage BIT           NOT NULL,
        amount        DECIMAL(10,2) NOT NULL,
        expiry_date   DATE          NOT NULL,
        status        VARCHAR(20)   NOT NULL DEFAULT 'Unused',
        customer_id   INT           NOT NULL,
        CONSTRAINT UQ_Voucher_code UNIQUE (promo_code),
        CONSTRAINT FK_Voucher_Customer FOREIGN KEY (customer_id) REFERENCES Customer(customer_id),
        CONSTRAINT CHK_Voucher_amount CHECK (amount > 0),
        CONSTRAINT CHK_Voucher_status CHECK (status IN ('Unused', 'Used'))
    );

    CREATE TABLE Cart (
        cart_id     INT IDENTITY(1,1) PRIMARY KEY,
        status      VARCHAR(20) NOT NULL DEFAULT 'Active',
        created_at  DATETIME    NOT NULL DEFAULT GETDATE(),
        customer_id INT         NOT NULL,
        address_id  INT         NOT NULL,
        CONSTRAINT FK_Cart_Customer FOREIGN KEY (customer_id) REFERENCES Customer(customer_id),
        CONSTRAINT FK_Cart_Address FOREIGN KEY (address_id) REFERENCES Address(address_id),
        CONSTRAINT CHK_Cart_status CHECK (status IN ('Active', 'Checked Out'))
    );

    CREATE TABLE CartItem (
        cart_id    INT           NOT NULL,
        product_id INT           NOT NULL,
        quantity   INT           NOT NULL,
        notes      VARCHAR(255)  NULL,
        unit_price DECIMAL(10,2) NULL,
        CONSTRAINT PK_CartItem PRIMARY KEY (cart_id, product_id),
        CONSTRAINT FK_CartItem_Cart FOREIGN KEY (cart_id) REFERENCES Cart(cart_id),
        CONSTRAINT FK_CartItem_Product FOREIGN KEY (product_id) REFERENCES Product(product_id),
        CONSTRAINT CHK_CartItem_quantity CHECK (quantity BETWEEN 1 AND 10)
    );

    CREATE TABLE Orders (
        order_id        INT IDENTITY(1,1) PRIMARY KEY,
        order_date      DATETIME      NOT NULL,
        status          VARCHAR(20)   NOT NULL DEFAULT 'Placed',
        discount_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
        total_amount    DECIMAL(10,2) NOT NULL,
        cart_id         INT           NOT NULL,
        zone_id         INT           NOT NULL,
        voucher_id      INT           NULL,
        CONSTRAINT UQ_Orders_cart UNIQUE (cart_id),
        CONSTRAINT FK_Orders_Cart FOREIGN KEY (cart_id) REFERENCES Cart(cart_id),
        CONSTRAINT FK_Orders_Zone FOREIGN KEY (zone_id) REFERENCES Zone(zone_id),
        CONSTRAINT FK_Orders_Voucher FOREIGN KEY (voucher_id) REFERENCES Voucher(voucher_id),
        CONSTRAINT CHK_Orders_status CHECK (status IN ('Placed', 'In Progress', 'Delivered', 'Cancelled'))
    );

    CREATE TABLE SubOrder (
        suborder_id  INT IDENTITY(1,1) PRIMARY KEY,
        status       VARCHAR(20)   NOT NULL DEFAULT 'Placed',
        total_price  DECIMAL(10,2) NOT NULL,
        delivery_fee DECIMAL(10,2) NOT NULL,
        order_id     INT           NOT NULL,
        business_id  INT           NOT NULL,
        CONSTRAINT UQ_SubOrder_order_business UNIQUE (order_id, business_id),
        CONSTRAINT FK_SubOrder_Orders FOREIGN KEY (order_id) REFERENCES Orders(order_id),
        CONSTRAINT FK_SubOrder_Business FOREIGN KEY (business_id) REFERENCES Business(business_id),
        CONSTRAINT CHK_SubOrder_status CHECK (status IN ('Placed', 'Assigned', 'Picked Up', 'Delivered', 'Cancelled'))
    );

    CREATE TABLE Delivery (
        delivery_id   INT IDENTITY(1,1) PRIMARY KEY,
        assigned_at   DATETIME NOT NULL,
        picked_up_at  DATETIME NULL,
        delivered_at  DATETIME NULL,
        tracking_time INT      NULL,
        rider_rating  INT      NULL,
        suborder_id   INT      NOT NULL,
        rider_id      INT      NOT NULL,
        CONSTRAINT UQ_Delivery_suborder UNIQUE (suborder_id),
        CONSTRAINT FK_Delivery_SubOrder FOREIGN KEY (suborder_id) REFERENCES SubOrder(suborder_id),
        CONSTRAINT FK_Delivery_Rider FOREIGN KEY (rider_id) REFERENCES Rider(rider_id),
        CONSTRAINT CHK_Delivery_rating CHECK (rider_rating BETWEEN 1 AND 5)
    );

    CREATE TABLE Payment (
        payment_id       INT IDENTITY(1,1) PRIMARY KEY,
        amount           DECIMAL(10,2) NOT NULL,
        currency         VARCHAR(3)    NOT NULL DEFAULT 'EGP',
        method           VARCHAR(20)   NOT NULL,
        transaction_date DATETIME      NOT NULL,
        refunded_amount  DECIMAL(10,2) NOT NULL DEFAULT 0,
        order_id         INT           NOT NULL,
        card_id          INT           NULL,
        CONSTRAINT UQ_Payment_order UNIQUE (order_id),
        CONSTRAINT FK_Payment_Orders FOREIGN KEY (order_id) REFERENCES Orders(order_id),
        CONSTRAINT FK_Payment_Card FOREIGN KEY (card_id) REFERENCES Card(card_id),
        CONSTRAINT CHK_Payment_method CHECK (method IN ('Cash', 'Card', 'Wallet')),
        CONSTRAINT CHK_Payment_refund CHECK (refunded_amount <= amount)
    );

    CREATE TABLE Feedback (
        feedback_id   INT IDENTITY(1,1) PRIMARY KEY,
        headline      VARCHAR(100) NOT NULL,
        description   VARCHAR(500) NULL,
        rating        INT          NOT NULL,
        feedback_date DATETIME     NOT NULL DEFAULT GETDATE(),
        suborder_id   INT          NOT NULL,
        CONSTRAINT UQ_Feedback_suborder UNIQUE (suborder_id),
        CONSTRAINT FK_Feedback_SubOrder FOREIGN KEY (suborder_id) REFERENCES SubOrder(suborder_id),
        CONSTRAINT CHK_Feedback_rating CHECK (rating BETWEEN 1 AND 5)
    );
END
GO
-- Student 4: Ibrahim elsaid
CREATE PROCEDURE dropAllTables
AS
BEGIN
    DROP TABLE Feedback;
    DROP TABLE Payment;
    DROP TABLE Delivery;
    DROP TABLE SubOrder;
    DROP TABLE Orders;
    DROP TABLE CartItem;
    DROP TABLE Cart;
    DROP TABLE Voucher;
    DROP TABLE Favorite_Product;
    DROP TABLE Favorite_Business;
    DROP TABLE Product;
    DROP TABLE Blacklist;
    DROP TABLE Pharmacy;
    DROP TABLE Restaurant;
    DROP TABLE Business_Phone;
    DROP TABLE Business;
    DROP TABLE Card;
    DROP TABLE Address;
    DROP TABLE Customer;
    DROP TABLE Rider;
    DROP TABLE Partner;
    DROP TABLE Admin;
    DROP TABLE User_Phone;
    DROP TABLE Users;
    DROP TABLE Zone;
END
GO
-- Student 4: Ibrahim elsaid
CREATE PROCEDURE dropAllProceduresFunctionsViews
AS
BEGIN

    DROP PROCEDURE createAllTables;
    DROP PROCEDURE dropAllTables;

    DROP VIEW allBusinessProfiles;
    DROP VIEW BusinessesPerZone;
    DROP VIEW BusinessRatingsSummary;
    DROP VIEW ActiveVouchers;
    DROP VIEW PendingBusinessApprovals;
    DROP VIEW RiderPerformanceSummary;
    DROP VIEW TopSellingProducts;
    DROP VIEW ZoneDeliveryPerformance;

    DROP PROCEDURE Customer_Register;
    DROP PROCEDURE Partner_Register;
    DROP PROCEDURE Rider_Register;
    DROP FUNCTION CustomerLoginValidation;
    DROP FUNCTION PartnerLoginValidation;
    DROP FUNCTION RiderLoginValidation;
    DROP FUNCTION AdminLoginValidation;
    DROP PROCEDURE Change_Password;

    DROP PROCEDURE Create_Admin;
    DROP PROCEDURE Approve_Business;
    DROP PROCEDURE Reject_Business;
    DROP PROCEDURE Suspend_Business;
    DROP PROCEDURE Reinstate_Business;
    DROP PROCEDURE Create_Zone;
    DROP PROCEDURE Update_Zone_Fee;
    DROP PROCEDURE Assign_Admin_Zone;
    DROP PROCEDURE Issue_Voucher;
    DROP PROCEDURE Blacklist_Customer;
    DROP PROCEDURE Lift_Customer_Blacklist;
    DROP FUNCTION ZoneOrderReport;
    DROP FUNCTION TopRiders;
    DROP FUNCTION Daily_Revenue_Report;

    DROP PROCEDURE Register_Business;
    DROP PROCEDURE Update_Business_Info;
    DROP PROCEDURE Upsert_Product;
    DROP PROCEDURE Toggle_Product_Status;
    DROP PROCEDURE Set_Product_Promotion;
    DROP FUNCTION BusinessSalesReport;
    DROP FUNCTION BusinessFeedbackOverview;

    DROP PROCEDURE Add_Customer_Address;
    DROP PROCEDURE Update_Delete_Customer_Address;
    DROP PROCEDURE Change_Active_Address;
    DROP PROCEDURE Add_Card;
    DROP PROCEDURE Create_Cart;
    DROP PROCEDURE Add_To_Cart;
    DROP PROCEDURE Remove_From_Cart;
    DROP PROCEDURE Checkout_Cart;
    DROP PROCEDURE Cancel_Order;
    DROP PROCEDURE Reorder;
    DROP PROCEDURE Submit_Feedback;
    DROP PROCEDURE Rate_Rider;
    DROP PROCEDURE Toggle_Favorite;
    DROP FUNCTION Calculate_Voucher_Discount;
    DROP FUNCTION My_Order_History;
    DROP FUNCTION My_Favorites;
    DROP FUNCTION Recommended_Products;

    DROP PROCEDURE Set_Rider_Availability;
    DROP PROCEDURE Mark_Picked_Up;
    DROP PROCEDURE Mark_Delivered;
    DROP FUNCTION My_Active_Deliveries;
    DROP FUNCTION My_Earnings;
    DROP FUNCTION My_Rating_Summary;
    DROP FUNCTION My_Delivery_History;

    DROP FUNCTION Search_Platform;
    DROP FUNCTION Reconcile_Order_Totals;
    DROP FUNCTION Nearby_Businesses_By_Category;
    DROP FUNCTION Platform_Health_Snapshot;

    DROP PROCEDURE Assign_Order_Deliveries;

END
GO

EXEC createAllTables;
GO
-- Student 2: Mohamed Wessam
CREATE VIEW allBusinessProfiles
AS
SELECT B.business_id,
       B.name AS business_name,
       CASE WHEN R.business_id IS NOT NULL THEN 'Restaurant'
            WHEN P.business_id IS NOT NULL THEN 'Pharmacy'
       END AS business_type,
       Z.zone_name,
       U.first_name + ' ' + U.last_name AS partner_name,
       B.status,
       B.opening_hour,
       B.closing_hour
FROM Business B
INNER JOIN Zone Z ON B.zone_id = Z.zone_id
INNER JOIN Users U ON B.partner_id = U.user_id
LEFT OUTER JOIN Restaurant R ON B.business_id = R.business_id
LEFT OUTER JOIN Pharmacy P ON B.business_id = P.business_id;
GO
-- Student 4: Ibrahim elsaid
CREATE VIEW BusinessesPerZone
AS
SELECT Z.zone_id,
       Z.zone_name,
       (SELECT COUNT(*)
        FROM Business B
        WHERE B.zone_id = Z.zone_id
          AND B.status = 'Active') AS business_count
FROM Zone Z;
GO
-- Student 5: Abdullah Hesham
CREATE VIEW BusinessRatingsSummary
AS
SELECT B.business_id,
       B.name AS business_name,
       (SELECT CAST(AVG(CAST(F.rating AS DECIMAL(10,2))) AS DECIMAL(10,2))
        FROM Feedback F
        INNER JOIN SubOrder S ON F.suborder_id = S.suborder_id
        WHERE S.business_id = B.business_id) AS avg_rating,
       (SELECT COUNT(*)
        FROM Feedback F
        INNER JOIN SubOrder S ON F.suborder_id = S.suborder_id
        WHERE S.business_id = B.business_id) AS ratings_count
FROM Business B;
GO
-- Student 1: Lina Yehia
CREATE VIEW ActiveVouchers
AS
SELECT voucher_id,
       promo_code,
       customer_id,
       is_percentage,
       amount,
       expiry_date
FROM Voucher
WHERE status = 'Unused'
  AND expiry_date >= CAST(GETDATE() AS DATE);
GO
-- Student 2: Mohamed Wessam
CREATE VIEW PendingBusinessApprovals
AS
SELECT B.business_id,
       B.name AS business_name,
       CASE WHEN R.business_id IS NOT NULL THEN 'Restaurant'
            WHEN P.business_id IS NOT NULL THEN 'Pharmacy'
       END AS business_type,
       Z.zone_name,
       U.first_name + ' ' + U.last_name AS partner_name
FROM Business B
INNER JOIN Zone Z ON B.zone_id = Z.zone_id
INNER JOIN Users U ON B.partner_id = U.user_id
LEFT OUTER JOIN Restaurant R ON B.business_id = R.business_id
LEFT OUTER JOIN Pharmacy P ON B.business_id = P.business_id
WHERE B.status = 'Pending';
GO
-- Student 5: Abdullah Hesham
CREATE VIEW RiderPerformanceSummary
AS
SELECT R.rider_id,
       U.first_name + ' ' + U.last_name AS rider_name,
       Z.zone_name,
       (SELECT COUNT(*)
        FROM Delivery D
        INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
        WHERE D.rider_id = R.rider_id
          AND S.status = 'Delivered') AS completed_deliveries,
       (SELECT CAST(AVG(CAST(D.rider_rating AS DECIMAL(10,2))) AS DECIMAL(10,2))
        FROM Delivery D
        WHERE D.rider_id = R.rider_id) AS avg_rating
FROM Rider R
INNER JOIN Users U ON R.rider_id = U.user_id
INNER JOIN Zone Z ON R.zone_id = Z.zone_id;
GO
-- Student 2: Mohamed Wessam
CREATE VIEW TopSellingProducts
AS
SELECT TOP 10
       X.product_id,
       P.name AS product_name,
       B.name AS business_name,
       CASE WHEN R.business_id IS NOT NULL THEN 'Restaurant'
            WHEN Ph.business_id IS NOT NULL THEN 'Pharmacy'
       END AS business_type,
       X.units_sold,
       X.total_revenue
FROM (SELECT CI.product_id,
             SUM(CI.quantity) AS units_sold,
             CAST(SUM(CI.quantity * CI.unit_price) AS DECIMAL(10,2)) AS total_revenue
      FROM CartItem CI
      INNER JOIN Orders O ON CI.cart_id = O.cart_id
      INNER JOIN Product P2 ON CI.product_id = P2.product_id
      INNER JOIN SubOrder S ON S.order_id = O.order_id
      WHERE S.business_id = P2.business_id
        AND S.status <> 'Cancelled'
      GROUP BY CI.product_id) X
INNER JOIN Product P ON X.product_id = P.product_id
INNER JOIN Business B ON P.business_id = B.business_id
LEFT OUTER JOIN Restaurant R ON B.business_id = R.business_id
LEFT OUTER JOIN Pharmacy Ph ON B.business_id = Ph.business_id
ORDER BY X.units_sold DESC, X.product_id;
GO
-- Student 5: Abdullah Hesham
CREATE VIEW ZoneDeliveryPerformance
AS
SELECT Z.zone_id,
       Z.zone_name,
       (SELECT COUNT(*)
        FROM Delivery D
        INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
        INNER JOIN Orders O ON S.order_id = O.order_id
        WHERE O.zone_id = Z.zone_id
          AND S.status = 'Delivered') AS delivery_count,
       (SELECT CAST(AVG(CAST(D.tracking_time AS DECIMAL(10,2))) AS DECIMAL(10,2))
        FROM Delivery D
        INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
        INNER JOIN Orders O ON S.order_id = O.order_id
        WHERE O.zone_id = Z.zone_id
          AND S.status = 'Delivered') AS avg_tracking_time
FROM Zone Z;
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Customer_Register
    @first_name VARCHAR(30),
    @middle_name VARCHAR(30),
    @last_name VARCHAR(30),
    @username VARCHAR(30),
    @password VARCHAR(30),
    @email VARCHAR(100),
    @phone CHAR(11),
    @dob DATE
AS
BEGIN
    DECLARE @user_id INT;

    IF @first_name IS NULL OR LEN(@first_name) = 0
       OR @last_name IS NULL OR LEN(@last_name) = 0
       OR @username IS NULL OR LEN(@username) = 0
       OR @password IS NULL OR LEN(@password) = 0
    BEGIN
        RETURN -1;
    END
    IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
    BEGIN
        RETURN -1;
    END
    IF @phone IS NULL OR @phone NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
    BEGIN
        RETURN -1;
    END
    IF @dob > CAST(GETDATE() AS DATE)
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Users WHERE username = @username OR email = @email)
    BEGIN
        RETURN -2;
    END

    INSERT INTO Users (first_name, middle_name, last_name, username, password, email, dob, account_status)
    VALUES (@first_name, @middle_name, @last_name, @username, @password, @email, @dob, 'Active');

    SELECT @user_id = user_id FROM Users WHERE username = @username;

    INSERT INTO Customer (customer_id, wallet_balance)
    VALUES (@user_id, 0);

    INSERT INTO User_Phone (user_id, phone)
    VALUES (@user_id, @phone);

    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Partner_Register
    @first_name VARCHAR(30),
    @middle_name VARCHAR(30),
    @last_name VARCHAR(30),
    @username VARCHAR(30),
    @password VARCHAR(30),
    @email VARCHAR(100),
    @phone CHAR(11),
    @dob DATE
AS
BEGIN
    DECLARE @user_id INT;

    IF @first_name IS NULL OR LEN(@first_name) = 0
       OR @last_name IS NULL OR LEN(@last_name) = 0
       OR @username IS NULL OR LEN(@username) = 0
       OR @password IS NULL OR LEN(@password) = 0
    BEGIN
        RETURN -1;
    END
    IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
    BEGIN
        RETURN -1;
    END
    IF @phone IS NULL OR @phone NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
    BEGIN
        RETURN -1;
    END
    IF @dob > CAST(GETDATE() AS DATE)
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Users WHERE username = @username OR email = @email)
    BEGIN
        RETURN -2;
    END

    INSERT INTO Users (first_name, middle_name, last_name, username, password, email, dob, account_status)
    VALUES (@first_name, @middle_name, @last_name, @username, @password, @email, @dob, 'Active');

    SELECT @user_id = user_id FROM Users WHERE username = @username;

    INSERT INTO Partner (partner_id)
    VALUES (@user_id);

    INSERT INTO User_Phone (user_id, phone)
    VALUES (@user_id, @phone);

    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Rider_Register
    @first_name VARCHAR(30),
    @middle_name VARCHAR(30),
    @last_name VARCHAR(30),
    @username VARCHAR(30),
    @password VARCHAR(30),
    @email VARCHAR(100),
    @phone CHAR(11),
    @dob DATE,
    @vehicle_type VARCHAR(30),
    @plate_no VARCHAR(15),
    @license_no VARCHAR(20),
    @zone_id INT
AS
BEGIN
    DECLARE @user_id INT;

    IF @first_name IS NULL OR LEN(@first_name) = 0
       OR @last_name IS NULL OR LEN(@last_name) = 0
       OR @username IS NULL OR LEN(@username) = 0
       OR @password IS NULL OR LEN(@password) = 0
    BEGIN
        RETURN -1;
    END
    IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
    BEGIN
        RETURN -1;
    END
    IF @phone IS NULL OR @phone NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
    BEGIN
        RETURN -1;
    END
    IF @dob > CAST(GETDATE() AS DATE)
    BEGIN
        RETURN -1;
    END
    IF @vehicle_type IS NULL OR LEN(@vehicle_type) = 0
       OR @plate_no IS NULL OR LEN(@plate_no) = 0
       OR @license_no IS NULL OR LEN(@license_no) = 0
    BEGIN
        RETURN -1;
    END
    IF @zone_id IS NULL OR NOT EXISTS (SELECT 1 FROM Zone WHERE zone_id = @zone_id)
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Users WHERE username = @username OR email = @email)
    BEGIN
        RETURN -2;
    END
    IF EXISTS (SELECT 1 FROM Rider WHERE plate_no = @plate_no OR license_no = @license_no)
    BEGIN
        RETURN -2;
    END

    INSERT INTO Users (first_name, middle_name, last_name, username, password, email, dob, account_status)
    VALUES (@first_name, @middle_name, @last_name, @username, @password, @email, @dob, 'Active');

    SELECT @user_id = user_id FROM Users WHERE username = @username;

    INSERT INTO Rider (rider_id, vehicle_type, plate_no, license_no, is_available, zone_id)
    VALUES (@user_id, @vehicle_type, @plate_no, @license_no, 1, @zone_id);

    INSERT INTO User_Phone (user_id, phone)
    VALUES (@user_id, @phone);

    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE FUNCTION dbo.CustomerLoginValidation (@username VARCHAR(30), @password VARCHAR(30))
RETURNS BIT
AS
BEGIN
    IF EXISTS (SELECT 1
               FROM Users U
               INNER JOIN Customer C ON U.user_id = C.customer_id
               WHERE U.username = @username
                 AND U.password = @password
                 AND U.account_status = 'Active')
    BEGIN
        RETURN 1;
    END
    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE FUNCTION dbo.PartnerLoginValidation (@username VARCHAR(30), @password VARCHAR(30))
RETURNS BIT
AS
BEGIN
    IF EXISTS (SELECT 1
               FROM Users U
               INNER JOIN Partner P ON U.user_id = P.partner_id
               WHERE U.username = @username
                 AND U.password = @password
                 AND U.account_status = 'Active')
    BEGIN
        RETURN 1;
    END
    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE FUNCTION dbo.RiderLoginValidation (@username VARCHAR(30), @password VARCHAR(30))
RETURNS BIT
AS
BEGIN
    IF EXISTS (SELECT 1
               FROM Users U
               INNER JOIN Rider R ON U.user_id = R.rider_id
               WHERE U.username = @username
                 AND U.password = @password
                 AND U.account_status = 'Active')
    BEGIN
        RETURN 1;
    END
    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE FUNCTION dbo.AdminLoginValidation (@username VARCHAR(30), @password VARCHAR(30))
RETURNS BIT
AS
BEGIN
    IF EXISTS (SELECT 1
               FROM Users U
               INNER JOIN Admin A ON U.user_id = A.admin_id
               WHERE U.username = @username
                 AND U.password = @password
                 AND U.account_status = 'Active')
    BEGIN
        RETURN 1;
    END
    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Change_Password
    @user_id INT,
    @old_password VARCHAR(30),
    @new_password VARCHAR(30),
    @new_password_repeat VARCHAR(30),
    @success BIT OUTPUT
AS
BEGIN
    SELECT @success = 0;

    IF NOT EXISTS (SELECT 1 FROM Users WHERE user_id = @user_id AND password = @old_password)
    BEGIN
        RETURN -1;
    END
    IF @new_password IS NULL OR LEN(@new_password) = 0
    BEGIN
        RETURN -1;
    END
    IF @new_password_repeat IS NULL OR @new_password <> @new_password_repeat
    BEGIN
        RETURN -1;
    END
    IF @new_password = @old_password
    BEGIN
        RETURN -1;
    END

    UPDATE Users
    SET password = @new_password
    WHERE user_id = @user_id;

    SELECT @success = 1;
    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Create_Admin
    @first_name VARCHAR(30),
    @middle_name VARCHAR(30),
    @last_name VARCHAR(30),
    @username VARCHAR(30),
    @password VARCHAR(30),
    @email VARCHAR(100),
    @phone CHAR(11),
    @dob DATE,
    @role VARCHAR(20),
    @zone_id INT,
    @super_admin_id INT
AS
BEGIN
    DECLARE @user_id INT, @new_role VARCHAR(20);

    IF NOT EXISTS (SELECT 1 FROM Admin WHERE admin_id = @super_admin_id AND role = 'Super Admin')
    BEGIN
        RETURN -3;
    END

    IF @role IS NULL
    BEGIN
        SELECT @new_role = 'Super Admin';
    END
    ELSE
    BEGIN
        SELECT @new_role = @role;
    END

    IF @new_role NOT IN ('Super Admin', 'Zone Admin')
    BEGIN
        RETURN -1;
    END
    IF @new_role = 'Super Admin' AND @zone_id IS NOT NULL
    BEGIN
        RETURN -1;
    END
    IF @new_role = 'Zone Admin'
       AND (@zone_id IS NULL OR NOT EXISTS (SELECT 1 FROM Zone WHERE zone_id = @zone_id))
    BEGIN
        RETURN -1;
    END

    IF @first_name IS NULL OR LEN(@first_name) = 0
       OR @last_name IS NULL OR LEN(@last_name) = 0
       OR @username IS NULL OR LEN(@username) = 0
       OR @password IS NULL OR LEN(@password) = 0
    BEGIN
        RETURN -1;
    END
    IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
    BEGIN
        RETURN -1;
    END
    IF @phone IS NULL OR @phone NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
    BEGIN
        RETURN -1;
    END
    IF @dob > CAST(GETDATE() AS DATE)
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Users WHERE username = @username OR email = @email)
    BEGIN
        RETURN -2;
    END

    INSERT INTO Users (first_name, middle_name, last_name, username, password, email, dob, account_status)
    VALUES (@first_name, @middle_name, @last_name, @username, @password, @email, @dob, 'Active');

    SELECT @user_id = user_id FROM Users WHERE username = @username;

    INSERT INTO Admin (admin_id, role, zone_id)
    VALUES (@user_id, @new_role, @zone_id);

    INSERT INTO User_Phone (user_id, phone)
    VALUES (@user_id, @phone);

    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Approve_Business
    @business_id INT,
    @admin_id INT
AS
BEGIN
    DECLARE @business_status VARCHAR(20), @business_zone INT, @admin_role VARCHAR(20), @admin_zone INT;

    SELECT @business_status = status, @business_zone = zone_id
    FROM Business
    WHERE business_id = @business_id;

    IF @business_status IS NULL
    BEGIN
        RETURN -1;
    END

    SELECT @admin_role = role, @admin_zone = zone_id
    FROM Admin
    WHERE admin_id = @admin_id;

    IF @admin_role IS NULL
    BEGIN
        RETURN -3;
    END
    IF @admin_role = 'Zone Admin' AND (@admin_zone IS NULL OR @admin_zone <> @business_zone)
    BEGIN
        RETURN -3;
    END
    IF @business_status <> 'Pending'
    BEGIN
        RETURN -4;
    END

    UPDATE Business
    SET status = 'Active'
    WHERE business_id = @business_id;

    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Reject_Business
    @business_id INT,
    @admin_id INT
AS
BEGIN
    DECLARE @business_status VARCHAR(20), @business_zone INT, @admin_role VARCHAR(20), @admin_zone INT;

    SELECT @business_status = status, @business_zone = zone_id
    FROM Business
    WHERE business_id = @business_id;

    IF @business_status IS NULL
    BEGIN
        RETURN -1;
    END

    SELECT @admin_role = role, @admin_zone = zone_id
    FROM Admin
    WHERE admin_id = @admin_id;

    IF @admin_role IS NULL
    BEGIN
        RETURN -3;
    END
    IF @admin_role = 'Zone Admin' AND (@admin_zone IS NULL OR @admin_zone <> @business_zone)
    BEGIN
        RETURN -3;
    END
    IF @business_status <> 'Pending'
    BEGIN
        RETURN -4;
    END

    UPDATE Business
    SET status = 'Rejected'
    WHERE business_id = @business_id;

    RETURN 0;
END
GO
-- Student 4: Ibrahim elsaid
CREATE PROCEDURE Suspend_Business
    @business_id INT,
    @admin_id INT,
    @reason VARCHAR(255)
AS
BEGIN
    DECLARE @business_status VARCHAR(20), @business_zone INT, @admin_role VARCHAR(20), @admin_zone INT;

    SELECT @business_status = status, @business_zone = zone_id
    FROM Business
    WHERE business_id = @business_id;

    IF @business_status IS NULL
    BEGIN
        RETURN -1;
    END
    IF @reason IS NULL OR LEN(@reason) = 0
    BEGIN
        RETURN -1;
    END

    SELECT @admin_role = role, @admin_zone = zone_id
    FROM Admin
    WHERE admin_id = @admin_id;

    IF @admin_role IS NULL
    BEGIN
        RETURN -3;
    END
    IF @admin_role = 'Zone Admin' AND (@admin_zone IS NULL OR @admin_zone <> @business_zone)
    BEGIN
        RETURN -3;
    END
    IF @business_status <> 'Active'
    BEGIN
        RETURN -4;
    END

    UPDATE Business
    SET status = 'Suspended',
        suspension_reason = @reason
    WHERE business_id = @business_id;

    UPDATE Product
    SET is_available = 0
    WHERE business_id = @business_id;

    UPDATE Customer
    SET wallet_balance = wallet_balance +
        (SELECT SUM(CASE WHEN S.total_price + S.delivery_fee < P.amount - P.refunded_amount
                         THEN S.total_price + S.delivery_fee
                         ELSE P.amount - P.refunded_amount END)
         FROM SubOrder S
         INNER JOIN Payment P ON P.order_id = S.order_id
         INNER JOIN Orders O ON O.order_id = S.order_id
         INNER JOIN Cart C ON C.cart_id = O.cart_id
         WHERE S.business_id = @business_id
           AND S.status IN ('Placed', 'Assigned')
           AND P.method <> 'Cash'
           AND C.customer_id = Customer.customer_id)
    WHERE customer_id IN (SELECT C.customer_id
                          FROM SubOrder S
                          INNER JOIN Payment P ON P.order_id = S.order_id
                          INNER JOIN Orders O ON O.order_id = S.order_id
                          INNER JOIN Cart C ON C.cart_id = O.cart_id
                          WHERE S.business_id = @business_id
                            AND S.status IN ('Placed', 'Assigned')
                            AND P.method <> 'Cash');

    UPDATE Payment
    SET refunded_amount = refunded_amount +
        (SELECT CASE WHEN S.total_price + S.delivery_fee < Payment.amount - Payment.refunded_amount
                     THEN S.total_price + S.delivery_fee
                     ELSE Payment.amount - Payment.refunded_amount END
         FROM SubOrder S
         WHERE S.order_id = Payment.order_id
           AND S.business_id = @business_id)
    WHERE order_id IN (SELECT S.order_id
                       FROM SubOrder S
                       WHERE S.business_id = @business_id
                         AND S.status IN ('Placed', 'Assigned'));

    UPDATE Voucher
    SET status = 'Unused'
    WHERE voucher_id IN (SELECT O.voucher_id
                         FROM Orders O
                         WHERE O.order_id IN (SELECT S.order_id
                                              FROM SubOrder S
                                              WHERE S.business_id = @business_id
                                                AND S.status IN ('Placed', 'Assigned'))
                           AND NOT EXISTS (SELECT 1
                                           FROM SubOrder S2
                                           WHERE S2.order_id = O.order_id
                                             AND S2.business_id <> @business_id
                                             AND S2.status <> 'Cancelled'));

    UPDATE Orders
    SET status =
            CASE
                WHEN NOT EXISTS (SELECT 1 FROM SubOrder S2
                                 WHERE S2.order_id = Orders.order_id
                                   AND S2.business_id <> @business_id
                                   AND S2.status <> 'Cancelled')
                    THEN 'Cancelled'
                WHEN NOT EXISTS (SELECT 1 FROM SubOrder S2
                                 WHERE S2.order_id = Orders.order_id
                                   AND S2.business_id <> @business_id
                                   AND S2.status NOT IN ('Cancelled', 'Delivered'))
                    THEN 'Delivered'
                WHEN EXISTS (SELECT 1 FROM SubOrder S2
                             WHERE S2.order_id = Orders.order_id
                               AND S2.business_id <> @business_id
                               AND S2.status IN ('Picked Up', 'Delivered'))
                    THEN 'In Progress'
                ELSE 'Placed'
            END,
        voucher_id =
            CASE
                WHEN NOT EXISTS (SELECT 1 FROM SubOrder S2
                                 WHERE S2.order_id = Orders.order_id
                                   AND S2.business_id <> @business_id
                                   AND S2.status <> 'Cancelled')
                    THEN NULL
                ELSE voucher_id
            END
    WHERE order_id IN (SELECT S.order_id
                       FROM SubOrder S
                       WHERE S.business_id = @business_id
                         AND S.status IN ('Placed', 'Assigned'));

    UPDATE SubOrder
    SET status = 'Cancelled'
    WHERE business_id = @business_id
      AND status IN ('Placed', 'Assigned');

    RETURN 0;
END
GO
-- Student 4: Ibrahim elsaid
CREATE PROCEDURE Reinstate_Business
    @business_id INT,
    @super_admin_id INT
AS
BEGIN
    DECLARE @business_status VARCHAR(20);

    SELECT @business_status = status
    FROM Business
    WHERE business_id = @business_id;

    IF @business_status IS NULL
    BEGIN
        RETURN -1;
    END
    IF NOT EXISTS (SELECT 1 FROM Admin WHERE admin_id = @super_admin_id AND role = 'Super Admin')
    BEGIN
        RETURN -3;
    END
    IF @business_status <> 'Suspended'
    BEGIN
        RETURN -4;
    END

    UPDATE Business
    SET status = 'Active',
        suspension_reason = NULL
    WHERE business_id = @business_id;

    RETURN 0;
END
GO
-- Student 4: Ibrahim elsaid
CREATE PROCEDURE Create_Zone
    @zone_name VARCHAR(50),
    @delivery_fee DECIMAL(10,2),
    @super_admin_id INT
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Admin WHERE admin_id = @super_admin_id AND role = 'Super Admin')
    BEGIN
        RETURN -3;
    END
    IF @zone_name IS NULL OR LEN(@zone_name) = 0
    BEGIN
        RETURN -1;
    END
    IF @delivery_fee IS NULL OR @delivery_fee < 0
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Zone WHERE zone_name = @zone_name)
    BEGIN
        RETURN -2;
    END

    INSERT INTO Zone (zone_name, delivery_fee)
    VALUES (@zone_name, @delivery_fee);

    RETURN 0;
END
GO
-- Student 4: Ibrahim elsaid
CREATE PROCEDURE Update_Zone_Fee
    @zone_id INT,
    @new_fee DECIMAL(10,2),
    @super_admin_id INT
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Admin WHERE admin_id = @super_admin_id AND role = 'Super Admin')
    BEGIN
        RETURN -3;
    END
    IF @zone_id IS NULL OR NOT EXISTS (SELECT 1 FROM Zone WHERE zone_id = @zone_id)
    BEGIN
        RETURN -1;
    END
    IF @new_fee IS NULL OR @new_fee < 0
    BEGIN
        RETURN -1;
    END

    UPDATE Zone
    SET delivery_fee = @new_fee
    WHERE zone_id = @zone_id;

    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Assign_Admin_Zone
    @admin_id INT,
    @zone_id INT,
    @super_admin_id INT
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Admin WHERE admin_id = @super_admin_id AND role = 'Super Admin')
    BEGIN
        RETURN -3;
    END
    IF NOT EXISTS (SELECT 1 FROM Admin WHERE admin_id = @admin_id AND role = 'Zone Admin')
    BEGIN
        RETURN -1;
    END
    IF @zone_id IS NULL OR NOT EXISTS (SELECT 1 FROM Zone WHERE zone_id = @zone_id)
    BEGIN
        RETURN -1;
    END

    UPDATE Admin
    SET zone_id = @zone_id
    WHERE admin_id = @admin_id;

    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Issue_Voucher
    @customer_id INT,
    @promo_code VARCHAR(30),
    @is_percentage BIT,
    @amount DECIMAL(10,2),
    @expiry_date DATE,
    @admin_id INT
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Admin WHERE admin_id = @admin_id)
    BEGIN
        RETURN -3;
    END
    IF @customer_id IS NULL OR NOT EXISTS (SELECT 1 FROM Customer WHERE customer_id = @customer_id)
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Users WHERE user_id = @customer_id AND account_status = 'Blacklisted')
    BEGIN
        RETURN -3;
    END
    IF @promo_code IS NULL OR LEN(@promo_code) = 0
    BEGIN
        RETURN -1;
    END
    IF @is_percentage IS NULL OR @amount IS NULL OR @amount <= 0
    BEGIN
        RETURN -1;
    END
    IF @is_percentage = 1 AND (@amount < 1 OR @amount > 100)
    BEGIN
        RETURN -1;
    END
    IF @expiry_date IS NULL OR @expiry_date < CAST(GETDATE() AS DATE)
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Voucher WHERE promo_code = @promo_code)
    BEGIN
        RETURN -2;
    END

    INSERT INTO Voucher (promo_code, is_percentage, amount, expiry_date, status, customer_id)
    VALUES (@promo_code, @is_percentage, @amount, @expiry_date, 'Unused', @customer_id);

    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Blacklist_Customer
    @customer_id INT,
    @admin_id INT,
    @reason VARCHAR(255)
AS
BEGIN
    DECLARE @admin_role VARCHAR(20), @admin_zone INT;

    IF @customer_id IS NULL OR NOT EXISTS (SELECT 1 FROM Customer WHERE customer_id = @customer_id)
    BEGIN
        RETURN -1;
    END
    IF @reason IS NULL OR LEN(@reason) = 0
    BEGIN
        RETURN -1;
    END

    SELECT @admin_role = role, @admin_zone = zone_id
    FROM Admin
    WHERE admin_id = @admin_id;

    IF @admin_role IS NULL
    BEGIN
        RETURN -3;
    END
    IF @admin_role = 'Zone Admin'
       AND NOT EXISTS (SELECT 1 FROM Address
                       WHERE customer_id = @customer_id AND zone_id = @admin_zone)
    BEGIN
        RETURN -3;
    END
    IF EXISTS (SELECT 1 FROM Users WHERE user_id = @customer_id AND account_status = 'Blacklisted')
    BEGIN
        RETURN -4;
    END

    UPDATE Users
    SET account_status = 'Blacklisted'
    WHERE user_id = @customer_id;

    INSERT INTO Blacklist (customer_id, admin_id, reason)
    VALUES (@customer_id, @admin_id, @reason);

    UPDATE Customer
    SET wallet_balance = wallet_balance +
        (SELECT ISNULL(SUM(P.amount - P.refunded_amount), 0)
         FROM Payment P
         INNER JOIN Orders O ON P.order_id = O.order_id
         INNER JOIN Cart C ON O.cart_id = C.cart_id
         WHERE C.customer_id = @customer_id
           AND O.status <> 'Cancelled'
           AND NOT EXISTS (SELECT 1 FROM SubOrder S
                           WHERE S.order_id = O.order_id
                             AND S.status IN ('Picked Up', 'Delivered'))
           AND P.method <> 'Cash')
    WHERE customer_id = @customer_id;

    UPDATE Payment
    SET refunded_amount = amount
    WHERE order_id IN (SELECT O.order_id
                       FROM Orders O
                       INNER JOIN Cart C ON O.cart_id = C.cart_id
                       WHERE C.customer_id = @customer_id
                         AND O.status <> 'Cancelled'
                         AND NOT EXISTS (SELECT 1 FROM SubOrder S
                                         WHERE S.order_id = O.order_id
                                           AND S.status IN ('Picked Up', 'Delivered')));

    UPDATE Voucher
    SET status = 'Unused'
    WHERE voucher_id IN (SELECT O.voucher_id
                         FROM Orders O
                         INNER JOIN Cart C ON O.cart_id = C.cart_id
                         WHERE C.customer_id = @customer_id
                           AND O.status <> 'Cancelled'
                           AND NOT EXISTS (SELECT 1 FROM SubOrder S
                                           WHERE S.order_id = O.order_id
                                             AND S.status IN ('Picked Up', 'Delivered')));

    UPDATE SubOrder
    SET status = 'Cancelled'
    WHERE status IN ('Placed', 'Assigned')
      AND order_id IN (SELECT O.order_id
                       FROM Orders O
                       INNER JOIN Cart C ON O.cart_id = C.cart_id
                       WHERE C.customer_id = @customer_id
                         AND O.status <> 'Cancelled'
                         AND NOT EXISTS (SELECT 1 FROM SubOrder S
                                         WHERE S.order_id = O.order_id
                                           AND S.status IN ('Picked Up', 'Delivered')));

    UPDATE Orders
    SET status = 'Cancelled',
        voucher_id = NULL
    WHERE status <> 'Cancelled'
      AND cart_id IN (SELECT cart_id FROM Cart WHERE customer_id = @customer_id)
      AND NOT EXISTS (SELECT 1 FROM SubOrder S
                      WHERE S.order_id = Orders.order_id
                        AND S.status IN ('Picked Up', 'Delivered'));

    DELETE FROM Voucher
    WHERE customer_id = @customer_id
      AND status = 'Unused';

    RETURN 0;
END
GO
-- Student 1: Lina Yehia
CREATE PROCEDURE Lift_Customer_Blacklist
    @customer_id INT,
    @admin_id INT
AS
BEGIN
    DECLARE @blacklisting_admin INT;

    IF @customer_id IS NULL OR NOT EXISTS (SELECT 1 FROM Customer WHERE customer_id = @customer_id)
    BEGIN
        RETURN -1;
    END

    SELECT @blacklisting_admin = admin_id
    FROM Blacklist
    WHERE customer_id = @customer_id;

    IF @blacklisting_admin IS NULL
       OR NOT EXISTS (SELECT 1 FROM Users WHERE user_id = @customer_id AND account_status = 'Blacklisted')
    BEGIN
        RETURN -4;
    END
    IF @admin_id IS NULL OR @admin_id <> @blacklisting_admin
    BEGIN
        RETURN -3;
    END

    DELETE FROM Blacklist
    WHERE customer_id = @customer_id;

    UPDATE Users
    SET account_status = 'Active'
    WHERE user_id = @customer_id;

    RETURN 0;
END
GO

GO
-- Student 4: Ibrahim elsaid
CREATE FUNCTION dbo.ZoneOrderReport (@zone_id INT, @from_date DATE, @to_date DATE)
RETURNS TABLE
AS
RETURN
(
    SELECT Z.zone_id,
           Z.zone_name,
           (SELECT COUNT(*)
            FROM Orders O
            WHERE O.zone_id = Z.zone_id
              AND O.status <> 'Cancelled'
              AND CAST(O.order_date AS DATE) BETWEEN @from_date AND @to_date) AS number_of_orders,
           (SELECT CAST(AVG(O.total_amount) AS DECIMAL(10,2))
            FROM Orders O
            WHERE O.zone_id = Z.zone_id
              AND O.status <> 'Cancelled'
              AND CAST(O.order_date AS DATE) BETWEEN @from_date AND @to_date) AS avg_order_total,
           (SELECT CAST(ISNULL(SUM(S.total_price), 0) * 0.10 AS DECIMAL(10,2))
            FROM SubOrder S
            INNER JOIN Orders O ON S.order_id = O.order_id
            WHERE O.zone_id = Z.zone_id
              AND O.status <> 'Cancelled'
              AND S.status <> 'Cancelled'
              AND CAST(O.order_date AS DATE) BETWEEN @from_date AND @to_date) AS platform_commission
    FROM Zone Z
    WHERE Z.zone_id = @zone_id
      AND @from_date <= @to_date
);
GO
-- Student 5: Abdullah Hesham
CREATE FUNCTION dbo.TopRiders (@from_date DATE, @to_date DATE)
RETURNS TABLE
AS
RETURN
(
    SELECT T.rider_rank,
           T.rider_id,
           T.rider_name,
           T.completed_delivery_count
    FROM (SELECT C.rider_id,
                 U.first_name + ' ' + U.last_name AS rider_name,
                 C.completed_delivery_count,
                 1 + (SELECT COUNT(*)
                      FROM (SELECT D2.rider_id, COUNT(*) AS completed_delivery_count
                            FROM Delivery D2
                            INNER JOIN SubOrder S2 ON D2.suborder_id = S2.suborder_id
                            WHERE S2.status = 'Delivered'
                              AND CAST(D2.delivered_at AS DATE) BETWEEN @from_date AND @to_date
                            GROUP BY D2.rider_id) C2
                      WHERE C2.completed_delivery_count > C.completed_delivery_count
                         OR (C2.completed_delivery_count = C.completed_delivery_count
                             AND C2.rider_id < C.rider_id)) AS rider_rank
          FROM (SELECT D.rider_id, COUNT(*) AS completed_delivery_count
                FROM Delivery D
                INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
                WHERE S.status = 'Delivered'
                  AND CAST(D.delivered_at AS DATE) BETWEEN @from_date AND @to_date
                GROUP BY D.rider_id) C
          INNER JOIN Users U ON C.rider_id = U.user_id) T
    WHERE T.rider_rank <= 5
);
GO
-- Student 4: Ibrahim elsaid
CREATE FUNCTION dbo.Daily_Revenue_Report (@report_date DATE)
RETURNS TABLE
AS
RETURN
(
    SELECT Z.zone_name,
           'Restaurant' AS business_type,
           COUNT(*) AS number_of_suborders,
           CAST(SUM(S.total_price) AS DECIMAL(10,2)) AS gross_sales,
           CAST(SUM(S.delivery_fee) AS DECIMAL(10,2)) AS delivery_fees,
           CAST(SUM(S.total_price) * 0.10 AS DECIMAL(10,2)) AS platform_commission
    FROM SubOrder S
    INNER JOIN Orders O ON S.order_id = O.order_id
    INNER JOIN Zone Z ON O.zone_id = Z.zone_id
    INNER JOIN Restaurant R ON S.business_id = R.business_id
    WHERE S.status <> 'Cancelled'
      AND CAST(O.order_date AS DATE) = @report_date
    GROUP BY Z.zone_name

    UNION ALL

    SELECT Z.zone_name,
           'Pharmacy' AS business_type,
           COUNT(*) AS number_of_suborders,
           CAST(SUM(S.total_price) AS DECIMAL(10,2)) AS gross_sales,
           CAST(SUM(S.delivery_fee) AS DECIMAL(10,2)) AS delivery_fees,
           CAST(SUM(S.total_price) * 0.10 AS DECIMAL(10,2)) AS platform_commission
    FROM SubOrder S
    INNER JOIN Orders O ON S.order_id = O.order_id
    INNER JOIN Zone Z ON O.zone_id = Z.zone_id
    INNER JOIN Pharmacy P ON S.business_id = P.business_id
    WHERE S.status <> 'Cancelled'
      AND CAST(O.order_date AS DATE) = @report_date
    GROUP BY Z.zone_name
);
GO

GO
-- Student 2: Mohamed Wessam
CREATE PROCEDURE Register_Business
    @partner_id INT,
    @name VARCHAR(100),
    @description VARCHAR(255),
    @link_website VARCHAR(255),
    @zone_id INT,
    @opening_hour TIME,
    @closing_hour TIME,
    @expected_delivery_time INT,
    @phone CHAR(11),
    @business_type VARCHAR(20),
    @cuisine_type VARCHAR(50),
    @food_category VARCHAR(50),
    @pharmacy_type VARCHAR(50)
AS
BEGIN
    DECLARE @business_id INT, @old_status VARCHAR(20);

    IF @partner_id IS NULL OR NOT EXISTS (SELECT 1 FROM Partner WHERE partner_id = @partner_id)
    BEGIN
        RETURN -3;
    END
    IF @name IS NULL OR LEN(@name) = 0
    BEGIN
        RETURN -1;
    END
    IF @zone_id IS NULL OR NOT EXISTS (SELECT 1 FROM Zone WHERE zone_id = @zone_id)
    BEGIN
        RETURN -1;
    END
    IF @opening_hour IS NULL OR @closing_hour IS NULL
    BEGIN
        RETURN -1;
    END
    IF @expected_delivery_time IS NULL OR @expected_delivery_time <= 0
    BEGIN
        RETURN -1;
    END
    IF @phone IS NULL OR @phone NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
    BEGIN
        RETURN -1;
    END
    IF @business_type IS NULL OR @business_type NOT IN ('Restaurant', 'Pharmacy')
    BEGIN
        RETURN -1;
    END
    IF @business_type = 'Restaurant'
       AND (@cuisine_type IS NULL OR LEN(@cuisine_type) = 0
            OR @food_category IS NULL OR LEN(@food_category) = 0)
    BEGIN
        RETURN -1;
    END
    IF @business_type = 'Pharmacy'
       AND (@pharmacy_type IS NULL OR LEN(@pharmacy_type) = 0)
    BEGIN
        RETURN -1;
    END

    SELECT @business_id = business_id, @old_status = status
    FROM Business
    WHERE partner_id = @partner_id;

    IF @business_id IS NOT NULL AND @old_status <> 'Rejected'
    BEGIN
        RETURN -2;
    END

    IF @business_id IS NULL
    BEGIN
        INSERT INTO Business (name, description, link_website, opening_hour, closing_hour,
                              expected_delivery_time, status, suspension_reason, partner_id, zone_id)
        VALUES (@name, @description, @link_website, @opening_hour, @closing_hour,
                @expected_delivery_time, 'Pending', NULL, @partner_id, @zone_id);

        SELECT @business_id = business_id FROM Business WHERE partner_id = @partner_id;
    END
    ELSE
    BEGIN
        UPDATE Business
        SET name = @name,
            description = @description,
            link_website = @link_website,
            opening_hour = @opening_hour,
            closing_hour = @closing_hour,
            expected_delivery_time = @expected_delivery_time,
            status = 'Pending',
            suspension_reason = NULL,
            zone_id = @zone_id
        WHERE business_id = @business_id;

        DELETE FROM Business_Phone WHERE business_id = @business_id;
        DELETE FROM Restaurant WHERE business_id = @business_id;
        DELETE FROM Pharmacy WHERE business_id = @business_id;
    END

    INSERT INTO Business_Phone (business_id, phone)
    VALUES (@business_id, @phone);

    IF @business_type = 'Restaurant'
    BEGIN
        INSERT INTO Restaurant (business_id, cuisine_type, food_category)
        VALUES (@business_id, @cuisine_type, @food_category);
    END
    ELSE
    BEGIN
        INSERT INTO Pharmacy (business_id, pharmacy_type)
        VALUES (@business_id, @pharmacy_type);
    END

    RETURN 0;
END
GO
-- Student 2: Mohamed Wessam
CREATE PROCEDURE Update_Business_Info
    @business_id INT,
    @opening_hour TIME,
    @closing_hour TIME,
    @phone CHAR(11),
    @link_website VARCHAR(255)
AS
BEGIN
    IF @business_id IS NULL OR NOT EXISTS (SELECT 1 FROM Business WHERE business_id = @business_id)
    BEGIN
        RETURN -1;
    END
    IF @phone IS NOT NULL
       AND @phone NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
    BEGIN
        RETURN -1;
    END
    IF @phone IS NOT NULL
       AND EXISTS (SELECT 1 FROM Business_Phone WHERE business_id = @business_id AND phone = @phone)
    BEGIN
        RETURN -2;
    END

    UPDATE Business
    SET opening_hour = ISNULL(@opening_hour, opening_hour),
        closing_hour = ISNULL(@closing_hour, closing_hour),
        link_website = ISNULL(@link_website, link_website)
    WHERE business_id = @business_id;

    IF @phone IS NOT NULL
    BEGIN
        INSERT INTO Business_Phone (business_id, phone)
        VALUES (@business_id, @phone);
    END

    RETURN 0;
END
GO
-- Student 2: Mohamed Wessam
CREATE PROCEDURE Upsert_Product
    @business_id INT,
    @product_id INT,
    @name VARCHAR(100),
    @description VARCHAR(255),
    @category VARCHAR(50),
    @price DECIMAL(10,2),
    @is_available BIT
AS
BEGIN
    DECLARE @business_status VARCHAR(20), @owner_id INT, @discount DECIMAL(10,2);

    SELECT @business_status = status
    FROM Business
    WHERE business_id = @business_id;

    IF @business_status IS NULL
    BEGIN
        RETURN -1;
    END
    IF @business_status = 'Suspended'
    BEGIN
        RETURN -4;
    END

    IF @product_id IS NOT NULL
    BEGIN
        SELECT @owner_id = business_id, @discount = discount_amount
        FROM Product
        WHERE product_id = @product_id;

        IF @owner_id IS NULL
        BEGIN
            RETURN -1;
        END
        IF @owner_id <> @business_id
        BEGIN
            RETURN -3;
        END
    END

    IF @name IS NULL OR LEN(@name) = 0 OR @category IS NULL OR LEN(@category) = 0
    BEGIN
        RETURN -1;
    END
    IF @price IS NULL OR @price <= 0
    BEGIN
        RETURN -1;
    END

    IF @product_id IS NULL
    BEGIN
        INSERT INTO Product (name, description, category, price, discount_amount, is_available, business_id)
        VALUES (@name, @description, @category, @price, 0, ISNULL(@is_available, 1), @business_id);

        RETURN 0;
    END

    IF @discount > 0.5 * @price
    BEGIN
        RETURN -1;
    END

    UPDATE Product
    SET name = @name,
        description = @description,
        category = @category,
        price = @price,
        is_available = ISNULL(@is_available, is_available)
    WHERE product_id = @product_id;

    RETURN 0;
END
GO
-- Student 2: Mohamed Wessam
CREATE PROCEDURE Toggle_Product_Status
    @product_id INT,
    @is_available BIT
AS
BEGIN
    DECLARE @business_status VARCHAR(20);

    SELECT @business_status = B.status
    FROM Product P
    INNER JOIN Business B ON P.business_id = B.business_id
    WHERE P.product_id = @product_id;

    IF @business_status IS NULL
    BEGIN
        RETURN -1;
    END
    IF @is_available IS NULL
    BEGIN
        RETURN -1;
    END
    IF @is_available = 1 AND @business_status = 'Suspended'
    BEGIN
        RETURN -4;
    END

    UPDATE Product
    SET is_available = @is_available
    WHERE product_id = @product_id;

    RETURN 0;
END
GO
-- Student 2: Mohamed Wessam
CREATE PROCEDURE Set_Product_Promotion
    @product_id INT,
    @discount_amount DECIMAL(10,2)
AS
BEGIN
    DECLARE @price DECIMAL(10,2);

    SELECT @price = price
    FROM Product
    WHERE product_id = @product_id;

    IF @price IS NULL
    BEGIN
        RETURN -1;
    END
    IF @discount_amount IS NULL OR @discount_amount < 0 OR @discount_amount > 0.5 * @price
    BEGIN
        RETURN -1;
    END

    UPDATE Product
    SET discount_amount = @discount_amount
    WHERE product_id = @product_id;

    RETURN 0;
END
GO
-- Student 2: Mohamed Wessam
CREATE FUNCTION dbo.BusinessSalesReport (@business_id INT, @from_date DATE, @to_date DATE)
RETURNS TABLE
AS
RETURN
(
    SELECT P.product_id,
           P.name AS product_name,
           SUM(CI.quantity) AS units_sold,
           CAST(SUM(CI.quantity * CI.unit_price) AS DECIMAL(10,2)) AS revenue_per_product
    FROM CartItem CI
    INNER JOIN Orders O ON CI.cart_id = O.cart_id
    INNER JOIN Product P ON CI.product_id = P.product_id
    INNER JOIN SubOrder S ON S.order_id = O.order_id
    WHERE S.business_id = P.business_id
      AND P.business_id = @business_id
      AND S.status <> 'Cancelled'
      AND CAST(O.order_date AS DATE) BETWEEN @from_date AND @to_date
    GROUP BY P.product_id, P.name
);
GO
-- Student 5: Abdullah Hesham
CREATE FUNCTION dbo.BusinessFeedbackOverview (@business_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT (SELECT CAST(AVG(CAST(F.rating AS DECIMAL(10,2))) AS DECIMAL(10,2))
            FROM Feedback F INNER JOIN SubOrder S ON F.suborder_id = S.suborder_id
            WHERE S.business_id = B.business_id) AS avg_rating,
           (SELECT COUNT(*)
            FROM Feedback F INNER JOIN SubOrder S ON F.suborder_id = S.suborder_id
            WHERE S.business_id = B.business_id) AS number_of_feedbacks,
           (SELECT COUNT(*)
            FROM Feedback F INNER JOIN SubOrder S ON F.suborder_id = S.suborder_id
            WHERE S.business_id = B.business_id AND F.rating = 5) AS five_star,
           (SELECT COUNT(*)
            FROM Feedback F INNER JOIN SubOrder S ON F.suborder_id = S.suborder_id
            WHERE S.business_id = B.business_id AND F.rating = 4) AS four_star,
           (SELECT COUNT(*)
            FROM Feedback F INNER JOIN SubOrder S ON F.suborder_id = S.suborder_id
            WHERE S.business_id = B.business_id AND F.rating = 3) AS three_star,
           (SELECT COUNT(*)
            FROM Feedback F INNER JOIN SubOrder S ON F.suborder_id = S.suborder_id
            WHERE S.business_id = B.business_id AND F.rating = 2) AS two_star,
           (SELECT COUNT(*)
            FROM Feedback F INNER JOIN SubOrder S ON F.suborder_id = S.suborder_id
            WHERE S.business_id = B.business_id AND F.rating = 1) AS one_star
    FROM Business B
    WHERE B.business_id = @business_id
);
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Add_Customer_Address
    @customer_id INT,
    @description VARCHAR(150),
    @zone_id INT
AS
BEGIN
    IF @customer_id IS NULL OR NOT EXISTS (SELECT 1 FROM Customer WHERE customer_id = @customer_id)
    BEGIN
        RETURN -1;
    END
    IF @description IS NULL OR LEN(@description) = 0
    BEGIN
        RETURN -1;
    END
    IF @zone_id IS NULL OR NOT EXISTS (SELECT 1 FROM Zone WHERE zone_id = @zone_id)
    BEGIN
        RETURN -1;
    END

    UPDATE Address
    SET is_active = 0
    WHERE customer_id = @customer_id;

    INSERT INTO Address (description, is_active, customer_id, zone_id)
    VALUES (@description, 1, @customer_id, @zone_id);

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Update_Delete_Customer_Address
    @customer_id INT,
    @address_id INT,
    @description VARCHAR(150),
    @zone_id INT,
    @action VARCHAR(20)
AS
BEGIN
    DECLARE @owner_id INT, @is_active BIT;

    IF @action IS NULL OR @action NOT IN ('Update', 'Delete')
    BEGIN
        RETURN -1;
    END

    SELECT @owner_id = customer_id, @is_active = is_active
    FROM Address
    WHERE address_id = @address_id;

    IF @owner_id IS NULL
    BEGIN
        RETURN -1;
    END
    IF @customer_id IS NULL OR @owner_id <> @customer_id
    BEGIN
        RETURN -3;
    END

    IF EXISTS (SELECT 1
               FROM Orders O
               INNER JOIN Cart C ON O.cart_id = C.cart_id
               WHERE C.address_id = @address_id
                 AND O.status IN ('Placed', 'In Progress'))
    BEGIN
        RETURN -4;
    END

    IF @action = 'Update'
    BEGIN
        IF @description IS NULL OR LEN(@description) = 0
        BEGIN
            RETURN -1;
        END
        IF @zone_id IS NULL OR NOT EXISTS (SELECT 1 FROM Zone WHERE zone_id = @zone_id)
        BEGIN
            RETURN -1;
        END

        UPDATE Address
        SET description = @description,
            zone_id = @zone_id
        WHERE address_id = @address_id;

        RETURN 0;
    END

    IF EXISTS (SELECT 1 FROM Cart WHERE address_id = @address_id)
    BEGIN
        RETURN -4;
    END
    IF @is_active = 1
    BEGIN
        RETURN -4;
    END

    DELETE FROM Address
    WHERE address_id = @address_id;

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Change_Active_Address
    @customer_id INT,
    @new_address_id INT
AS
BEGIN
    DECLARE @owner_id INT;

    SELECT @owner_id = customer_id
    FROM Address
    WHERE address_id = @new_address_id;

    IF @owner_id IS NULL
    BEGIN
        RETURN -1;
    END
    IF @customer_id IS NULL OR @owner_id <> @customer_id
    BEGIN
        RETURN -3;
    END

    UPDATE Address
    SET is_active = 0
    WHERE customer_id = @customer_id
      AND address_id <> @new_address_id;

    UPDATE Address
    SET is_active = 1
    WHERE address_id = @new_address_id;

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Add_Card
    @customer_id INT,
    @card_no CHAR(16),
    @card_holder_name VARCHAR(100),
    @expiration_date DATE
AS
BEGIN
    IF @customer_id IS NULL OR NOT EXISTS (SELECT 1 FROM Customer WHERE customer_id = @customer_id)
    BEGIN
        RETURN -1;
    END

    IF @card_no IS NULL
       OR @card_no NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
    BEGIN
        RETURN -1;
    END
    IF @card_holder_name IS NULL OR LEN(@card_holder_name) = 0
    BEGIN
        RETURN -1;
    END
    IF @expiration_date IS NULL OR @expiration_date < CAST(GETDATE() AS DATE)
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Card WHERE customer_id = @customer_id AND card_no = @card_no)
    BEGIN
        RETURN -2;
    END

    INSERT INTO Card (card_no, card_holder_name, expiration_date, customer_id)
    VALUES (@card_no, @card_holder_name, @expiration_date, @customer_id);

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Create_Cart
    @customer_id INT
AS
BEGIN
    DECLARE @address_id INT;

    IF @customer_id IS NULL OR NOT EXISTS (SELECT 1 FROM Customer WHERE customer_id = @customer_id)
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Users WHERE user_id = @customer_id AND account_status = 'Blacklisted')
    BEGIN
        RETURN -3;
    END

    SELECT @address_id = address_id
    FROM Address
    WHERE customer_id = @customer_id
      AND is_active = 1;

    IF @address_id IS NULL
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Cart WHERE address_id = @address_id AND status = 'Active')
    BEGIN
        RETURN -2;
    END

    INSERT INTO Cart (status, created_at, customer_id, address_id)
    VALUES ('Active', GETDATE(), @customer_id, @address_id);

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Add_To_Cart
    @cart_id INT,
    @product_id INT,
    @quantity INT,
    @notes VARCHAR(255)
AS
BEGIN
    DECLARE @cart_status VARCHAR(20), @customer_id INT, @address_id INT, @zone_id INT,
            @current_quantity INT;

    SELECT @cart_status = status, @customer_id = customer_id, @address_id = address_id
    FROM Cart
    WHERE cart_id = @cart_id;

    IF @cart_status IS NULL
    BEGIN
        RETURN -1;
    END
    IF @product_id IS NULL OR NOT EXISTS (SELECT 1 FROM Product WHERE product_id = @product_id)
    BEGIN
        RETURN -1;
    END
    IF @quantity IS NULL OR @quantity < 1
    BEGIN
        RETURN -1;
    END
    IF @cart_status <> 'Active'
    BEGIN
        RETURN -4;
    END
    IF EXISTS (SELECT 1 FROM Users WHERE user_id = @customer_id AND account_status = 'Blacklisted')
    BEGIN
        RETURN -3;
    END

    IF NOT EXISTS (SELECT 1 FROM Address
                   WHERE address_id = @address_id AND customer_id = @customer_id AND is_active = 1)
    BEGIN
        RETURN -4;
    END

    IF NOT EXISTS (SELECT 1
                   FROM Product P
                   INNER JOIN Business B ON P.business_id = B.business_id
                   WHERE P.product_id = @product_id
                     AND P.is_available = 1
                     AND B.status = 'Active')
    BEGIN
        RETURN -4;
    END

    SELECT @zone_id = zone_id FROM Address WHERE address_id = @address_id;

    IF NOT EXISTS (SELECT 1
                   FROM Product P
                   INNER JOIN Business B ON P.business_id = B.business_id
                   WHERE P.product_id = @product_id
                     AND B.zone_id = @zone_id)
    BEGIN
        RETURN -5;
    END

    SELECT @current_quantity = quantity
    FROM CartItem
    WHERE cart_id = @cart_id AND product_id = @product_id;

    IF @current_quantity IS NULL
    BEGIN
        IF @quantity > 10
        BEGIN
            RETURN -6;
        END

        INSERT INTO CartItem (cart_id, product_id, quantity, notes, unit_price)
        VALUES (@cart_id, @product_id, @quantity, @notes, NULL);

        RETURN 0;
    END

    IF @current_quantity + @quantity > 10
    BEGIN
        RETURN -6;
    END

    IF @notes IS NULL
    BEGIN
        UPDATE CartItem
        SET quantity = quantity + @quantity
        WHERE cart_id = @cart_id AND product_id = @product_id;
    END
    ELSE
    BEGIN
        UPDATE CartItem
        SET quantity = quantity + @quantity,
            notes = @notes
        WHERE cart_id = @cart_id AND product_id = @product_id;
    END

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Remove_From_Cart
    @cart_id INT,
    @product_id INT
AS
BEGIN
    DECLARE @cart_status VARCHAR(20), @customer_id INT;

    SELECT @cart_status = status, @customer_id = customer_id
    FROM Cart
    WHERE cart_id = @cart_id;

    IF @cart_status IS NULL
    BEGIN
        RETURN -1;
    END
    IF @cart_status <> 'Active'
    BEGIN
        RETURN -4;
    END
    IF EXISTS (SELECT 1 FROM Users WHERE user_id = @customer_id AND account_status = 'Blacklisted')
    BEGIN
        RETURN -3;
    END
    IF NOT EXISTS (SELECT 1 FROM CartItem WHERE cart_id = @cart_id AND product_id = @product_id)
    BEGIN
        RETURN -9;
    END

    DELETE FROM CartItem
    WHERE cart_id = @cart_id AND product_id = @product_id;

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE FUNCTION dbo.Calculate_Voucher_Discount (@voucher_id INT, @order_subtotal DECIMAL(10,2))
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @discount DECIMAL(10,2), @is_percentage BIT, @amount DECIMAL(10,2),
            @status VARCHAR(20), @expiry_date DATE;

    IF @order_subtotal IS NULL OR @order_subtotal < 0
    BEGIN
        RETURN -1;
    END

    SELECT @is_percentage = is_percentage, @amount = amount,
           @status = status, @expiry_date = expiry_date
    FROM Voucher
    WHERE voucher_id = @voucher_id;

    IF @status IS NULL OR @status <> 'Unused' OR @expiry_date < CAST(GETDATE() AS DATE)
    BEGIN
        RETURN 0;
    END

    IF @is_percentage = 1
    BEGIN
        SELECT @discount = @order_subtotal * @amount / 100;
    END
    ELSE
    BEGIN
        SELECT @discount = @amount;
    END

    IF @discount > @order_subtotal
    BEGIN
        SELECT @discount = @order_subtotal;
    END

    RETURN @discount;
END
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Assign_Order_Deliveries
    @order_id INT,
    @zone_id INT
AS
BEGIN
    DECLARE @suborder_id INT, @rider_id INT;

    SELECT TOP 1 @suborder_id = S.suborder_id
    FROM SubOrder S
    WHERE S.order_id = @order_id
      AND NOT EXISTS (SELECT 1 FROM Delivery D WHERE D.suborder_id = S.suborder_id)
    ORDER BY S.business_id;

    IF @suborder_id IS NULL
    BEGIN
        RETURN 0;
    END

    SELECT TOP 1 @rider_id = R.rider_id
    FROM Rider R
    INNER JOIN Users U ON R.rider_id = U.user_id
    LEFT OUTER JOIN (SELECT D.rider_id, COUNT(*) AS active_deliveries
                     FROM Delivery D
                     INNER JOIN SubOrder S ON S.suborder_id = D.suborder_id
                     WHERE S.status IN ('Assigned', 'Picked Up')
                     GROUP BY D.rider_id) A ON A.rider_id = R.rider_id
    WHERE R.zone_id = @zone_id
      AND R.is_available = 1
      AND U.account_status = 'Active'
    ORDER BY ISNULL(A.active_deliveries, 0), R.rider_id;

    IF @rider_id IS NULL
    BEGIN
        RETURN -8;
    END

    INSERT INTO Delivery (assigned_at, picked_up_at, delivered_at, tracking_time, rider_rating,
                          suborder_id, rider_id)
    VALUES (GETDATE(), NULL, NULL, NULL, NULL, @suborder_id, @rider_id);

    UPDATE SubOrder
    SET status = 'Assigned'
    WHERE suborder_id = @suborder_id;

    EXEC Assign_Order_Deliveries @order_id, @zone_id;

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Checkout_Cart
    @cart_id INT,
    @voucher_id INT,
    @payment_method VARCHAR(20),
    @card_id INT
AS
BEGIN
    DECLARE @cart_status VARCHAR(20), @customer_id INT, @address_id INT, @zone_id INT,
            @delivery_fee DECIMAL(10,2), @subtotal DECIMAL(10,2), @business_count INT,
            @discount DECIMAL(10,2), @total DECIMAL(10,2), @wallet_balance DECIMAL(10,2),
            @voucher_owner INT, @voucher_status VARCHAR(20), @voucher_expiry DATE,
            @now TIME, @today DATE, @order_id INT, @charged_card INT;

    SELECT @now = CAST(GETDATE() AS TIME), @today = CAST(GETDATE() AS DATE);

    SELECT @cart_status = status, @customer_id = customer_id, @address_id = address_id
    FROM Cart
    WHERE cart_id = @cart_id;

    IF @cart_status IS NULL
    BEGIN
        RETURN -1;
    END
    IF @payment_method IS NULL OR @payment_method NOT IN ('Cash', 'Card', 'Wallet')
    BEGIN
        RETURN -1;
    END

    IF @cart_status <> 'Active'
    BEGIN
        RETURN -4;
    END
    IF NOT EXISTS (SELECT 1 FROM CartItem WHERE cart_id = @cart_id)
    BEGIN
        RETURN -9;
    END

    IF EXISTS (SELECT 1 FROM Users WHERE user_id = @customer_id AND account_status = 'Blacklisted')
    BEGIN
        RETURN -3;
    END

    IF NOT EXISTS (SELECT 1 FROM Address
                   WHERE address_id = @address_id AND customer_id = @customer_id AND is_active = 1)
    BEGIN
        RETURN -4;
    END

    SELECT @zone_id = zone_id FROM Address WHERE address_id = @address_id;

    IF EXISTS (SELECT 1
               FROM CartItem CI
               INNER JOIN Product P ON CI.product_id = P.product_id
               INNER JOIN Business B ON P.business_id = B.business_id
               WHERE CI.cart_id = @cart_id
                 AND (P.is_available = 0 OR B.status <> 'Active'))
    BEGIN
        RETURN -4;
    END

    IF EXISTS (SELECT 1
               FROM CartItem CI
               INNER JOIN Product P ON CI.product_id = P.product_id
               INNER JOIN Business B ON P.business_id = B.business_id
               WHERE CI.cart_id = @cart_id
                 AND B.zone_id <> @zone_id)
    BEGIN
        RETURN -5;
    END

    IF EXISTS (SELECT 1
               FROM CartItem CI
               INNER JOIN Product P ON CI.product_id = P.product_id
               INNER JOIN Business B ON P.business_id = B.business_id
               WHERE CI.cart_id = @cart_id
                 AND NOT (    B.opening_hour = B.closing_hour
                          OR (B.opening_hour < B.closing_hour
                              AND @now >= B.opening_hour AND @now < B.closing_hour)
                          OR (B.opening_hour > B.closing_hour
                              AND (@now >= B.opening_hour OR @now < B.closing_hour))))
    BEGIN
        RETURN -4;
    END

    IF @voucher_id IS NOT NULL
    BEGIN
        SELECT @voucher_owner = customer_id, @voucher_status = status, @voucher_expiry = expiry_date
        FROM Voucher
        WHERE voucher_id = @voucher_id;

        IF @voucher_owner IS NULL
        BEGIN
            RETURN -1;
        END
        IF @voucher_owner <> @customer_id
        BEGIN
            RETURN -3;
        END
        IF @voucher_status <> 'Unused'
        BEGIN
            RETURN -4;
        END
        IF @voucher_expiry < @today
        BEGIN
            RETURN -1;
        END
    END

    SELECT @delivery_fee = delivery_fee FROM Zone WHERE zone_id = @zone_id;

    SELECT @subtotal = SUM(CI.quantity * (P.price - P.discount_amount)),
           @business_count = COUNT(DISTINCT P.business_id)
    FROM CartItem CI
    INNER JOIN Product P ON CI.product_id = P.product_id
    WHERE CI.cart_id = @cart_id;

    IF @voucher_id IS NULL
    BEGIN
        SELECT @discount = 0;
    END
    ELSE
    BEGIN
        SELECT @discount = dbo.Calculate_Voucher_Discount(@voucher_id, @subtotal);
    END

    SELECT @total = @subtotal + @business_count * @delivery_fee - @discount;

    IF @payment_method = 'Card'
    BEGIN
        IF @card_id IS NULL
           OR NOT EXISTS (SELECT 1 FROM Card
                          WHERE card_id = @card_id
                            AND customer_id = @customer_id
                            AND expiration_date >= @today)
        BEGIN
            RETURN -7;
        END
        SELECT @charged_card = @card_id;
    END
    IF @payment_method = 'Wallet'
    BEGIN
        SELECT @wallet_balance = wallet_balance FROM Customer WHERE customer_id = @customer_id;

        IF @wallet_balance < @total
        BEGIN
            RETURN -7;
        END
    END

    IF NOT EXISTS (SELECT 1
                   FROM Rider R
                   INNER JOIN Users U ON R.rider_id = U.user_id
                   WHERE R.zone_id = @zone_id
                     AND R.is_available = 1
                     AND U.account_status = 'Active')
    BEGIN
        RETURN -8;
    END

    UPDATE CartItem
    SET unit_price = (SELECT P.price - P.discount_amount
                      FROM Product P
                      WHERE P.product_id = CartItem.product_id)
    WHERE cart_id = @cart_id;

    INSERT INTO Orders (order_date, status, discount_amount, total_amount, cart_id, zone_id, voucher_id)
    VALUES (GETDATE(), 'Placed', @discount, @total, @cart_id, @zone_id, @voucher_id);

    SELECT @order_id = order_id FROM Orders WHERE cart_id = @cart_id;

    INSERT INTO SubOrder (status, total_price, delivery_fee, order_id, business_id)
    SELECT 'Placed', SUM(CI.quantity * CI.unit_price), @delivery_fee, @order_id, P.business_id
    FROM CartItem CI
    INNER JOIN Product P ON CI.product_id = P.product_id
    WHERE CI.cart_id = @cart_id
    GROUP BY P.business_id;

    EXEC Assign_Order_Deliveries @order_id, @zone_id;

    IF @voucher_id IS NOT NULL
    BEGIN
        UPDATE Voucher
        SET status = 'Used'
        WHERE voucher_id = @voucher_id;
    END

    INSERT INTO Payment (amount, currency, method, transaction_date, refunded_amount, order_id, card_id)
    VALUES (@total, 'EGP', @payment_method, GETDATE(), 0, @order_id, @charged_card);

    IF @payment_method = 'Wallet'
    BEGIN
        UPDATE Customer
        SET wallet_balance = wallet_balance - @total
        WHERE customer_id = @customer_id;
    END

    UPDATE Cart
    SET status = 'Checked Out'
    WHERE cart_id = @cart_id;

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Cancel_Order
    @order_id INT
AS
BEGIN
    DECLARE @order_status VARCHAR(20), @voucher_id INT, @customer_id INT,
            @method VARCHAR(20), @refund DECIMAL(10,2);

    SELECT @order_status = O.status, @voucher_id = O.voucher_id, @customer_id = C.customer_id
    FROM Orders O
    INNER JOIN Cart C ON O.cart_id = C.cart_id
    WHERE O.order_id = @order_id;

    IF @order_status IS NULL
    BEGIN
        RETURN -1;
    END
    IF @order_status = 'Cancelled'
    BEGIN
        RETURN -4;
    END
    IF EXISTS (SELECT 1 FROM SubOrder
               WHERE order_id = @order_id AND status IN ('Picked Up', 'Delivered'))
    BEGIN
        RETURN -4;
    END

    SELECT @method = method, @refund = amount - refunded_amount
    FROM Payment
    WHERE order_id = @order_id;

    UPDATE SubOrder
    SET status = 'Cancelled'
    WHERE order_id = @order_id
      AND status IN ('Placed', 'Assigned');

    UPDATE Orders
    SET status = 'Cancelled',
        voucher_id = NULL
    WHERE order_id = @order_id;

    IF @refund IS NOT NULL
    BEGIN
        UPDATE Payment
        SET refunded_amount = refunded_amount + @refund
        WHERE order_id = @order_id;

        IF @method <> 'Cash'
        BEGIN
            UPDATE Customer
            SET wallet_balance = wallet_balance + @refund
            WHERE customer_id = @customer_id;
        END
    END

    IF @voucher_id IS NOT NULL
    BEGIN
        UPDATE Voucher
        SET status = 'Unused'
        WHERE voucher_id = @voucher_id;
    END

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE PROCEDURE Reorder
    @order_id INT,
    @address_id INT
AS
BEGIN
    DECLARE @customer_id INT, @old_cart_id INT, @order_zone INT,
            @address_owner INT, @address_zone INT, @new_cart_id INT;

    SELECT @customer_id = C.customer_id, @old_cart_id = C.cart_id, @order_zone = O.zone_id
    FROM Orders O
    INNER JOIN Cart C ON O.cart_id = C.cart_id
    WHERE O.order_id = @order_id;

    IF @customer_id IS NULL
    BEGIN
        RETURN -1;
    END

    SELECT @address_owner = customer_id, @address_zone = zone_id
    FROM Address
    WHERE address_id = @address_id;

    IF @address_owner IS NULL
    BEGIN
        RETURN -1;
    END
    IF EXISTS (SELECT 1 FROM Users WHERE user_id = @customer_id AND account_status = 'Blacklisted')
    BEGIN
        RETURN -3;
    END
    IF @address_owner <> @customer_id
    BEGIN
        RETURN -3;
    END
    IF @address_zone <> @order_zone
    BEGIN
        RETURN -5;
    END
    IF EXISTS (SELECT 1 FROM Cart WHERE address_id = @address_id AND status = 'Active')
    BEGIN
        RETURN -2;
    END
    IF NOT EXISTS (SELECT 1
                   FROM CartItem CI
                   INNER JOIN Product P ON CI.product_id = P.product_id
                   INNER JOIN Business B ON P.business_id = B.business_id
                   WHERE CI.cart_id = @old_cart_id
                     AND P.is_available = 1
                     AND B.status = 'Active'
                     AND B.zone_id = @address_zone)
    BEGIN
        RETURN -9;
    END

    UPDATE Address
    SET is_active = 0
    WHERE customer_id = @customer_id
      AND address_id <> @address_id;

    UPDATE Address
    SET is_active = 1
    WHERE address_id = @address_id;

    INSERT INTO Cart (status, created_at, customer_id, address_id)
    VALUES ('Active', GETDATE(), @customer_id, @address_id);

    SELECT @new_cart_id = cart_id
    FROM Cart
    WHERE address_id = @address_id AND status = 'Active';

    INSERT INTO CartItem (cart_id, product_id, quantity, notes, unit_price)
    SELECT @new_cart_id, CI.product_id, CI.quantity, CI.notes, NULL
    FROM CartItem CI
    INNER JOIN Product P ON CI.product_id = P.product_id
    INNER JOIN Business B ON P.business_id = B.business_id
    WHERE CI.cart_id = @old_cart_id
      AND P.is_available = 1
      AND B.status = 'Active'
      AND B.zone_id = @address_zone;

    RETURN 0;
END
GO
-- Student 5: Abdullah Hesham
CREATE PROCEDURE Submit_Feedback
    @suborder_id INT,
    @headline VARCHAR(100),
    @description VARCHAR(500),
    @rating INT
AS
BEGIN
    DECLARE @status VARCHAR(20);

    SELECT @status = status
    FROM SubOrder
    WHERE suborder_id = @suborder_id;

    IF @status IS NULL
    BEGIN
        RETURN -1;
    END
    IF @headline IS NULL OR LEN(@headline) = 0
    BEGIN
        RETURN -1;
    END
    IF @rating IS NULL OR @rating < 1 OR @rating > 5
    BEGIN
        RETURN -1;
    END
    IF @status <> 'Delivered'
    BEGIN
        RETURN -4;
    END
    IF EXISTS (SELECT 1 FROM Feedback WHERE suborder_id = @suborder_id)
    BEGIN
        RETURN -2;
    END

    INSERT INTO Feedback (headline, description, rating, feedback_date, suborder_id)
    VALUES (@headline, @description, @rating, GETDATE(), @suborder_id);

    RETURN 0;
END
GO
-- Student 5: Abdullah Hesham
CREATE PROCEDURE Rate_Rider
    @suborder_id INT,
    @rider_rating INT
AS
BEGIN
    DECLARE @status VARCHAR(20), @delivery_id INT, @old_rating INT;

    SELECT @status = S.status, @delivery_id = D.delivery_id, @old_rating = D.rider_rating
    FROM SubOrder S
    INNER JOIN Delivery D ON S.suborder_id = D.suborder_id
    WHERE S.suborder_id = @suborder_id;

    IF @delivery_id IS NULL
    BEGIN
        RETURN -1;
    END
    IF @rider_rating IS NULL OR @rider_rating < 1 OR @rider_rating > 5
    BEGIN
        RETURN -1;
    END
    IF @status <> 'Delivered'
    BEGIN
        RETURN -4;
    END
    IF @old_rating IS NOT NULL
    BEGIN
        RETURN -2;
    END

    UPDATE Delivery
    SET rider_rating = @rider_rating
    WHERE delivery_id = @delivery_id;

    RETURN 0;
END
GO
-- Student 3: Omar Ayman
CREATE FUNCTION dbo.My_Order_History (@customer_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT O.order_id,
           O.order_date,
           Z.zone_name,
           O.status,
           (SELECT COUNT(*) FROM SubOrder S WHERE S.order_id = O.order_id) AS number_of_suborders,
           O.discount_amount,
           O.total_amount,
           P.method AS payment_method,
           P.refunded_amount
    FROM Orders O
    INNER JOIN Cart C ON O.cart_id = C.cart_id
    INNER JOIN Zone Z ON O.zone_id = Z.zone_id
    LEFT OUTER JOIN Payment P ON P.order_id = O.order_id
    WHERE C.customer_id = @customer_id
);
GO

GO
-- Student 2: Mohamed Wessam
CREATE PROCEDURE Toggle_Favorite
    @customer_id INT,
    @item_id INT,
    @item_type VARCHAR(20)
AS
BEGIN
    IF @item_type IS NULL OR @item_type NOT IN ('Business', 'Product')
    BEGIN
        RETURN -1;
    END
    IF @customer_id IS NULL OR NOT EXISTS (SELECT 1 FROM Customer WHERE customer_id = @customer_id)
    BEGIN
        RETURN -1;
    END

    IF @item_type = 'Business'
    BEGIN
        IF @item_id IS NULL OR NOT EXISTS (SELECT 1 FROM Business WHERE business_id = @item_id)
        BEGIN
            RETURN -1;
        END

        IF EXISTS (SELECT 1 FROM Favorite_Business WHERE customer_id = @customer_id AND business_id = @item_id)
        BEGIN
            DELETE FROM Favorite_Business
            WHERE customer_id = @customer_id AND business_id = @item_id;
        END
        ELSE
        BEGIN
            INSERT INTO Favorite_Business (customer_id, business_id)
            VALUES (@customer_id, @item_id);
        END

        RETURN 0;
    END

    IF @item_id IS NULL OR NOT EXISTS (SELECT 1 FROM Product WHERE product_id = @item_id)
    BEGIN
        RETURN -1;
    END

    IF EXISTS (SELECT 1 FROM Favorite_Product WHERE customer_id = @customer_id AND product_id = @item_id)
    BEGIN
        DELETE FROM Favorite_Product
        WHERE customer_id = @customer_id AND product_id = @item_id;
    END
    ELSE
    BEGIN
        INSERT INTO Favorite_Product (customer_id, product_id)
        VALUES (@customer_id, @item_id);
    END

    RETURN 0;
END
GO
-- Student 2: Mohamed Wessam
CREATE FUNCTION dbo.My_Favorites (@customer_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT P.product_id,
           P.name AS product_name,
           B.name AS business_name,
           CAST(CASE WHEN P.is_available = 1 AND B.status = 'Active' THEN 1 ELSE 0 END AS BIT) AS is_orderable
    FROM Favorite_Product F
    INNER JOIN Product P ON F.product_id = P.product_id
    INNER JOIN Business B ON P.business_id = B.business_id
    WHERE F.customer_id = @customer_id
);
GO
-- Student 5: Abdullah Hesham
CREATE FUNCTION dbo.Recommended_Products (@customer_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP 10
           P.product_id,
           P.name AS product_name,
           B.name AS business_name,
           P.category,
           CAST(P.price - P.discount_amount AS DECIMAL(10,2)) AS final_price
    FROM Product P
    INNER JOIN Business B ON P.business_id = B.business_id
    INNER JOIN (SELECT P2.category, SUM(CI.quantity) AS units_ordered
                FROM CartItem CI
                INNER JOIN Cart C ON CI.cart_id = C.cart_id
                INNER JOIN Orders O ON C.cart_id = O.cart_id
                INNER JOIN Product P2 ON CI.product_id = P2.product_id
                WHERE C.customer_id = @customer_id
                GROUP BY P2.category) K ON K.category = P.category
    WHERE P.is_available = 1
      AND B.status = 'Active'
      AND B.zone_id = (SELECT A.zone_id
                       FROM Address A
                       WHERE A.customer_id = @customer_id
                         AND A.is_active = 1)
      AND NOT EXISTS (SELECT 1
                      FROM CartItem CI
                      INNER JOIN Cart C ON CI.cart_id = C.cart_id
                      INNER JOIN Orders O ON C.cart_id = O.cart_id
                      WHERE C.customer_id = @customer_id
                        AND CI.product_id = P.product_id)
    ORDER BY K.units_ordered DESC, P.product_id
);
GO
-- Student 5: Abdullah Hesham
CREATE PROCEDURE Set_Rider_Availability
    @rider_id INT,
    @is_available BIT
AS
BEGIN
    IF @rider_id IS NULL OR NOT EXISTS (SELECT 1 FROM Rider WHERE rider_id = @rider_id)
    BEGIN
        RETURN -3;
    END
    IF @is_available IS NULL
    BEGIN
        RETURN -1;
    END

    UPDATE Rider
    SET is_available = @is_available
    WHERE rider_id = @rider_id;

    RETURN 0;
END
GO
-- Student 5: Abdullah Hesham
CREATE FUNCTION dbo.My_Active_Deliveries (@rider_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT D.delivery_id,
           S.order_id,
           S.suborder_id,
           B.name AS business_name,
           U.first_name + ' ' + U.last_name AS customer_name,
           A.description AS address_description,
           Z.zone_name,
           S.status,
           D.assigned_at
    FROM Delivery D
    INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
    INNER JOIN Business B ON S.business_id = B.business_id
    INNER JOIN Orders O ON S.order_id = O.order_id
    INNER JOIN Zone Z ON O.zone_id = Z.zone_id
    INNER JOIN Cart C ON O.cart_id = C.cart_id
    INNER JOIN Address A ON C.address_id = A.address_id
    INNER JOIN Users U ON C.customer_id = U.user_id
    WHERE D.rider_id = @rider_id
      AND S.status IN ('Assigned', 'Picked Up')
);
GO
-- Student 5: Abdullah Hesham
CREATE PROCEDURE Mark_Picked_Up
    @delivery_id INT
AS
BEGIN
    DECLARE @suborder_id INT, @order_id INT, @status VARCHAR(20);

    SELECT @suborder_id = S.suborder_id, @order_id = S.order_id, @status = S.status
    FROM Delivery D
    INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
    WHERE D.delivery_id = @delivery_id;

    IF @suborder_id IS NULL
    BEGIN
        RETURN -1;
    END
    IF @status <> 'Assigned'
    BEGIN
        RETURN -4;
    END

    UPDATE Delivery
    SET picked_up_at = GETDATE()
    WHERE delivery_id = @delivery_id;

    UPDATE SubOrder
    SET status = 'Picked Up'
    WHERE suborder_id = @suborder_id;

    UPDATE Orders
    SET status = CASE
                     WHEN NOT EXISTS (SELECT 1 FROM SubOrder S
                                      WHERE S.order_id = Orders.order_id
                                        AND S.status <> 'Cancelled')
                         THEN 'Cancelled'
                     WHEN NOT EXISTS (SELECT 1 FROM SubOrder S
                                      WHERE S.order_id = Orders.order_id
                                        AND S.status NOT IN ('Cancelled', 'Delivered'))
                         THEN 'Delivered'
                     WHEN EXISTS (SELECT 1 FROM SubOrder S
                                  WHERE S.order_id = Orders.order_id
                                    AND S.status IN ('Picked Up', 'Delivered'))
                         THEN 'In Progress'
                     ELSE 'Placed'
                 END
    WHERE order_id = @order_id;

    RETURN 0;
END
GO
-- Student 5: Abdullah Hesham
CREATE PROCEDURE Mark_Delivered
    @delivery_id INT
AS
BEGIN
    DECLARE @suborder_id INT, @order_id INT, @status VARCHAR(20),
            @picked_up_at DATETIME, @delivered_at DATETIME, @tracking_time INT;

    SELECT @suborder_id = S.suborder_id, @order_id = S.order_id, @status = S.status,
           @picked_up_at = D.picked_up_at
    FROM Delivery D
    INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
    WHERE D.delivery_id = @delivery_id;

    IF @suborder_id IS NULL
    BEGIN
        RETURN -1;
    END
    IF @status <> 'Picked Up' OR @picked_up_at IS NULL
    BEGIN
        RETURN -4;
    END

    SELECT @delivered_at = GETDATE();

    SELECT @tracking_time = CAST(CAST(@delivered_at AS FLOAT) * 1440 + 0.00001 AS INT)
                          - CAST(CAST(@picked_up_at AS FLOAT) * 1440 + 0.00001 AS INT);

    UPDATE Delivery
    SET delivered_at = @delivered_at,
        tracking_time = @tracking_time
    WHERE delivery_id = @delivery_id;

    UPDATE SubOrder
    SET status = 'Delivered'
    WHERE suborder_id = @suborder_id;

    UPDATE Orders
    SET status = CASE
                     WHEN NOT EXISTS (SELECT 1 FROM SubOrder S
                                      WHERE S.order_id = Orders.order_id
                                        AND S.status <> 'Cancelled')
                         THEN 'Cancelled'
                     WHEN NOT EXISTS (SELECT 1 FROM SubOrder S
                                      WHERE S.order_id = Orders.order_id
                                        AND S.status NOT IN ('Cancelled', 'Delivered'))
                         THEN 'Delivered'
                     WHEN EXISTS (SELECT 1 FROM SubOrder S
                                  WHERE S.order_id = Orders.order_id
                                    AND S.status IN ('Picked Up', 'Delivered'))
                         THEN 'In Progress'
                     ELSE 'Placed'
                 END
    WHERE order_id = @order_id;

    RETURN 0;
END
GO
-- Student 5: Abdullah Hesham
CREATE FUNCTION dbo.My_Earnings (@rider_id INT, @from_date DATE, @to_date DATE)
RETURNS TABLE
AS
RETURN
(
    SELECT (SELECT COUNT(*)
            FROM Delivery D INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
            WHERE D.rider_id = R.rider_id
              AND S.status = 'Delivered'
              AND CAST(D.delivered_at AS DATE) BETWEEN @from_date AND @to_date) AS completed_deliveries,
           (SELECT CAST(ISNULL(SUM(S.delivery_fee), 0) AS DECIMAL(10,2))
            FROM Delivery D INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
            WHERE D.rider_id = R.rider_id
              AND S.status = 'Delivered'
              AND CAST(D.delivered_at AS DATE) BETWEEN @from_date AND @to_date) AS total_delivery_fees,
           (SELECT CAST(ISNULL(SUM(S.delivery_fee), 0) * 0.80 AS DECIMAL(10,2))
            FROM Delivery D INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
            WHERE D.rider_id = R.rider_id
              AND S.status = 'Delivered'
              AND CAST(D.delivered_at AS DATE) BETWEEN @from_date AND @to_date) AS total_earnings
    FROM Rider R
    WHERE R.rider_id = @rider_id
      AND @from_date <= @to_date
);
GO
-- Student 5: Abdullah Hesham
CREATE FUNCTION dbo.My_Rating_Summary (@rider_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT (SELECT CAST(AVG(CAST(D.rider_rating AS DECIMAL(10,2))) AS DECIMAL(10,2))
            FROM Delivery D WHERE D.rider_id = R.rider_id) AS avg_rating,
           (SELECT COUNT(D.rider_rating)
            FROM Delivery D WHERE D.rider_id = R.rider_id) AS ratings_count,
           (SELECT COUNT(*) FROM Delivery D WHERE D.rider_id = R.rider_id AND D.rider_rating = 5) AS five_star,
           (SELECT COUNT(*) FROM Delivery D WHERE D.rider_id = R.rider_id AND D.rider_rating = 4) AS four_star,
           (SELECT COUNT(*) FROM Delivery D WHERE D.rider_id = R.rider_id AND D.rider_rating = 3) AS three_star,
           (SELECT COUNT(*) FROM Delivery D WHERE D.rider_id = R.rider_id AND D.rider_rating = 2) AS two_star,
           (SELECT COUNT(*) FROM Delivery D WHERE D.rider_id = R.rider_id AND D.rider_rating = 1) AS one_star
    FROM Rider R
    WHERE R.rider_id = @rider_id
);
GO
-- Student 5: Abdullah Hesham
CREATE FUNCTION dbo.My_Delivery_History (@rider_id INT, @from_date DATE, @to_date DATE)
RETURNS TABLE
AS
RETURN
(
    SELECT D.delivery_id,
           S.order_id,
           B.name AS business_name,
           S.status,
           D.assigned_at,
           D.picked_up_at,
           D.delivered_at,
           D.tracking_time
    FROM Delivery D
    INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
    INNER JOIN Business B ON S.business_id = B.business_id
    WHERE D.rider_id = @rider_id
      AND S.status IN ('Delivered', 'Cancelled')
      AND CAST(D.assigned_at AS DATE) BETWEEN @from_date AND @to_date
);
GO
-- Student 2: Mohamed Wessam
CREATE FUNCTION dbo.Search_Platform (@customer_id INT, @keyword VARCHAR(100))
RETURNS TABLE
AS
RETURN
(
    SELECT B.business_id,
           B.name AS business_name,
           CASE WHEN B.name = @keyword THEN 1
                WHEN B.name LIKE @keyword + '%' THEN 2
                ELSE 3
           END AS priority
    FROM Business B
    WHERE B.status = 'Active'
      AND LEN(@keyword) > 0
      AND B.name LIKE '%' + @keyword + '%'
      AND B.zone_id = (SELECT A.zone_id
                       FROM Address A
                       WHERE A.customer_id = @customer_id
                         AND A.is_active = 1)
);
GO
-- Student 5: Abdullah Hesham
CREATE FUNCTION dbo.Reconcile_Order_Totals ()
RETURNS TABLE
AS
RETURN
(
    SELECT O.order_id,
           CAST(ISNULL((SELECT SUM(S.total_price + S.delivery_fee)
                        FROM SubOrder S
                        WHERE S.order_id = O.order_id), 0) - O.discount_amount AS DECIMAL(10,2)) AS expected_total,
           O.total_amount AS order_total,
           P.amount AS payment_amount
    FROM Orders O
    LEFT OUTER JOIN Payment P ON P.order_id = O.order_id
    WHERE P.payment_id IS NULL
       OR P.amount <> O.total_amount
       OR ISNULL((SELECT SUM(S.total_price + S.delivery_fee)
                  FROM SubOrder S
                  WHERE S.order_id = O.order_id), 0) - O.discount_amount <> O.total_amount
);
GO
-- Student 2: Mohamed Wessam
CREATE FUNCTION dbo.Nearby_Businesses_By_Category (@address_id INT, @product_category VARCHAR(50))
RETURNS TABLE
AS
RETURN
(
    SELECT B.business_id,
           B.name AS business_name,
           Z.zone_name,
           CAST(CASE WHEN B.zone_id = (SELECT A.zone_id FROM Address A WHERE A.address_id = @address_id)
                     THEN 1 ELSE 0 END AS BIT) AS same_zone,
           (SELECT CAST(AVG(CAST(D.tracking_time AS DECIMAL(10,2))) AS DECIMAL(10,2))
            FROM Delivery D
            INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
            INNER JOIN Orders O ON S.order_id = O.order_id
            WHERE O.zone_id = B.zone_id
              AND S.status = 'Delivered') AS zone_avg_delivery_time
    FROM Business B
    INNER JOIN Zone Z ON B.zone_id = Z.zone_id
    WHERE B.status = 'Active'
      AND EXISTS (SELECT 1 FROM Address A WHERE A.address_id = @address_id)
      AND EXISTS (SELECT 1
                  FROM Product P
                  WHERE P.business_id = B.business_id
                    AND P.is_available = 1
                    AND P.category = @product_category)
);
GO

GO
-- Student 5: Abdullah Hesham
CREATE FUNCTION dbo.Platform_Health_Snapshot ()
RETURNS TABLE
AS
RETURN
(
    SELECT (SELECT COUNT(*) FROM Business WHERE status = 'Active') AS active_businesses,
           (SELECT COUNT(*) FROM Rider WHERE is_available = 1) AS available_riders,
           (SELECT COUNT(*) FROM Orders
            WHERE CAST(order_date AS DATE) = CAST(GETDATE() AS DATE)) AS orders_today,
           (SELECT CAST(AVG(CAST(D.tracking_time AS DECIMAL(10,2))) AS DECIMAL(10,2))
            FROM Delivery D INNER JOIN SubOrder S ON D.suborder_id = S.suborder_id
            WHERE S.status = 'Delivered'
              AND CAST(D.delivered_at AS DATE) = CAST(GETDATE() AS DATE)) AS avg_delivery_time_today,
           (SELECT COUNT(*) FROM Feedback
            WHERE rating <= 2
              AND CAST(feedback_date AS DATE) = CAST(GETDATE() AS DATE)) AS low_ratings_today
);
GO
