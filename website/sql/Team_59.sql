-- Team 59 — Milestone 3 helpers
-- Run after the given database script (MS3_Database_Solution.sql) and seed_data.sql.
-- These are read-only helpers the website pages need; they do not change any data.

USE LocalDeliveryMarketplace_Team_00;
GO

-- The full name of a user, for the header of every page (partners have no profile helper).
CREATE FUNCTION h_UserName (@user_id INT)
RETURNS VARCHAR(100)
AS
BEGIN
    RETURN (SELECT first_name + ' ' + last_name FROM Users WHERE user_id = @user_id);
END;
GO

-- The product categories customers can browse by (Nearby_Businesses_By_Category needs one).
CREATE VIEW h_ProductCategories
AS
SELECT DISTINCT p.category
FROM Product p
INNER JOIN Business b ON b.business_id = p.business_id
WHERE p.is_available = 1 AND b.status = 'Active';
GO

-- The days that have orders, so the "Revenue of a day" page can suggest them.
CREATE VIEW h_OrderDays
AS
SELECT DISTINCT CAST(order_date AS DATE) AS order_day
FROM Orders;
GO

-- My favorite businesses (My_Favorites lists favorite products only).
CREATE FUNCTION h_MyFavoriteBusinesses (@customer_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT b.business_id, b.name AS business_name, z.zone_name, b.status
    FROM Favorite_Business f
    INNER JOIN Business b ON b.business_id = f.business_id
    INNER JOIN Zone z ON z.zone_id = b.zone_id
    WHERE f.customer_id = @customer_id
);
GO
