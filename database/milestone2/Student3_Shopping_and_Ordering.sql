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
