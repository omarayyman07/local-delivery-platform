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
