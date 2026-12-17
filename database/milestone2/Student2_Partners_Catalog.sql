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
