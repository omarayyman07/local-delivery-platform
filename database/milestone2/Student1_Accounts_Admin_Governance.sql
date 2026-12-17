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
