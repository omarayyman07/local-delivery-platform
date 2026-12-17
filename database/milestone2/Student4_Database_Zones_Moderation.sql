-- Student 4: Ibrahim elsaid
CREATE DATABASE LocalDeliveryMarketplace_Team_XX;
GO
USE LocalDeliveryMarketplace_Team_XX;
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
