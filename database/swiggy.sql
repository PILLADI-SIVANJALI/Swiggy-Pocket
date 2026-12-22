-- =====================================================
-- SWIGGY POCKET
-- STUDENT WEEKLY FOOD BUDGET & MEAL RECOMMENDATION SYSTEM
-- WITH 5+1 LOYALTY REWARD PROGRAM
-- =====================================================

DROP DATABASE IF EXISTS SwiggyPocket;
CREATE DATABASE SwiggyPocket;
USE SwiggyPocket;


-- =====================================================
-- 1. STUDENT DETAILS
-- =====================================================

CREATE TABLE Students (
    student_id INT AUTO_INCREMENT PRIMARY KEY,
    student_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255),
    college_name VARCHAR(150),
    phone_number VARCHAR(15),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- =====================================================
-- 2. ORDER REWARDS
-- =====================================================

CREATE TABLE Order_Rewards (
    reward_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL UNIQUE,
    completed_orders INT NOT NULL DEFAULT 0,
    free_order_available BOOLEAN NOT NULL DEFAULT FALSE,
    total_rewards_redeemed INT NOT NULL DEFAULT 0,

    FOREIGN KEY (student_id)
        REFERENCES Students(student_id),

    CHECK (completed_orders BETWEEN 0 AND 5),
    CHECK (total_rewards_redeemed >= 0)
);


-- =====================================================
-- 3. WEEKLY BUDGET
-- =====================================================

CREATE TABLE Weekly_Budget (
    weekly_budget_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    week_start DATE NOT NULL,
    week_end DATE NOT NULL,
    total_budget DECIMAL(10,2) NOT NULL,

    UNIQUE (student_id, week_start),

    FOREIGN KEY (student_id)
        REFERENCES Students(student_id),

    CHECK (total_budget > 0)
);


-- =====================================================
-- 4. RESTAURANTS
-- =====================================================

CREATE TABLE Restaurants (
    restaurant_id INT AUTO_INCREMENT PRIMARY KEY,
    restaurant_name VARCHAR(150) NOT NULL,
    location VARCHAR(200),
    restaurant_rating DECIMAL(2,1) DEFAULT 0.0,
    delivery_time INT,
    is_active BOOLEAN DEFAULT TRUE,

    CHECK (restaurant_rating BETWEEN 0 AND 5)
);


-- =====================================================
-- 5. MEALS
-- =====================================================

CREATE TABLE Meals (
    meal_id INT AUTO_INCREMENT PRIMARY KEY,
    restaurant_id INT NOT NULL,
    meal_name VARCHAR(150) NOT NULL,
    category VARCHAR(100),
    food_type VARCHAR(50),
    price DECIMAL(10,2) NOT NULL,
    meal_rating DECIMAL(2,1) DEFAULT 0.0,
    description VARCHAR(500),
    is_available BOOLEAN DEFAULT TRUE,

    FOREIGN KEY (restaurant_id)
        REFERENCES Restaurants(restaurant_id),

    CHECK (price >= 0),
    CHECK (meal_rating BETWEEN 0 AND 5)
);


-- =====================================================
-- 6. STUDENT EXPENSES
-- =====================================================

CREATE TABLE Expenses (
    expense_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    meal_id INT,
    expense_amount DECIMAL(10,2) NOT NULL,
    expense_date DATE NOT NULL,
    expense_note VARCHAR(255),

    FOREIGN KEY (student_id)
        REFERENCES Students(student_id),

    FOREIGN KEY (meal_id)
        REFERENCES Meals(meal_id),

    CHECK (expense_amount >= 0)
);


-- =====================================================
-- 7. FOOD PREFERENCES
-- =====================================================

CREATE TABLE Food_Preferences (
    preference_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    food_type VARCHAR(50),
    preferred_category VARCHAR(100),

    FOREIGN KEY (student_id)
        REFERENCES Students(student_id)
);


-- =====================================================
-- 8. OFFERS
-- =====================================================

CREATE TABLE Offers (
    offer_id INT AUTO_INCREMENT PRIMARY KEY,
    offer_name VARCHAR(150) NOT NULL,
    discount_percentage DECIMAL(5,2),
    minimum_order DECIMAL(10,2),
    valid_until DATE,
    is_active BOOLEAN DEFAULT TRUE
);


-- =====================================================
-- 9. ORDERS
-- =====================================================

CREATE TABLE Orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    meal_id INT NOT NULL,

    meal_price DECIMAL(10,2) NOT NULL,
    amount_paid DECIMAL(10,2) NOT NULL,

    total_amount DECIMAL(10,2)
        GENERATED ALWAYS AS (amount_paid) STORED,

    reward_used BOOLEAN DEFAULT FALSE,

    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    order_status VARCHAR(30) DEFAULT 'Placed',
    payment_method VARCHAR(50),

    FOREIGN KEY (student_id)
        REFERENCES Students(student_id),

    FOREIGN KEY (meal_id)
        REFERENCES Meals(meal_id),

    CHECK (meal_price >= 0),
    CHECK (amount_paid >= 0)
);


-- =====================================================
-- 10. ORDER ITEMS
-- =====================================================

CREATE TABLE Order_Items (
    order_item_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    meal_id INT NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    item_price DECIMAL(10,2) NOT NULL,

    FOREIGN KEY (order_id)
        REFERENCES Orders(order_id),

    FOREIGN KEY (meal_id)
        REFERENCES Meals(meal_id),

    CHECK (quantity > 0),
    CHECK (item_price >= 0)
);


-- =====================================================
-- 11. FOOD REVIEWS
-- =====================================================

CREATE TABLE Food_Reviews (
    review_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    meal_id INT NOT NULL,
    rating INT NOT NULL,
    review_text VARCHAR(500),
    review_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (student_id)
        REFERENCES Students(student_id),

    FOREIGN KEY (meal_id)
        REFERENCES Meals(meal_id),

    CHECK (rating BETWEEN 1 AND 5)
);


-- =====================================================
-- 12. FAVOURITE MEALS
-- =====================================================

CREATE TABLE Favourite_Meals (
    favourite_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    meal_id INT NOT NULL,

    UNIQUE (student_id, meal_id),

    FOREIGN KEY (student_id)
        REFERENCES Students(student_id),

    FOREIGN KEY (meal_id)
        REFERENCES Meals(meal_id)
);


-- =====================================================
-- 13. INSERT 10 RESTAURANTS
-- =====================================================

INSERT INTO Restaurants
(restaurant_name, location, restaurant_rating, delivery_time)
VALUES
('Campus Tiffin Hub', 'College Gate', 4.2, 20),
('Spice Junction', 'Main Road', 4.3, 30),
('South Indian Corner', 'College Road', 4.5, 20),
('Urban Bites', 'Market Street', 4.1, 25),
('Foodie Express', 'Bus Stand Road', 4.4, 35),
('Green Bowl Cafe', 'University Road', 4.3, 25),
('Royal Meals', 'Main Market', 4.5, 35),
('Dosa Street', 'Near Hostel', 4.2, 20),
('Rice Bowl Kitchen', 'Station Road', 4.0, 30),
('Snack O Clock', 'College Junction', 4.1, 15);


-- =====================================================
-- 14. INSERT 40 MEALS
-- =====================================================

INSERT INTO Meals
(restaurant_id, meal_name, category, food_type,
 price, meal_rating, description)
VALUES

-- Campus Tiffin Hub
(1, 'Idli Sambar', 'Breakfast', 'Vegetarian', 30, 4.5, 'Idli with sambar and chutney'),
(1, 'Plain Dosa', 'Breakfast', 'Vegetarian', 40, 4.3, 'Crispy plain dosa'),
(1, 'Veg Meals', 'Lunch', 'Vegetarian', 70, 4.6, 'Traditional veg meals'),
(1, 'Curd Rice', 'Lunch', 'Vegetarian', 45, 4.2, 'Fresh curd rice'),

-- Spice Junction
(2, 'Veg Fried Rice', 'Lunch', 'Vegetarian', 65, 4.1, 'Vegetable fried rice'),
(2, 'Egg Fried Rice', 'Dinner', 'Egg', 75, 4.4, 'Fried rice with egg'),
(2, 'Chicken Fried Rice', 'Dinner', 'Non-Vegetarian', 100, 4.5, 'Chicken fried rice'),
(2, 'Gobi Manchurian', 'Snacks', 'Vegetarian', 60, 4.3, 'Crispy gobi'),

-- South Indian Corner
(3, 'Masala Dosa', 'Breakfast', 'Vegetarian', 50, 4.7, 'Dosa with potato masala'),
(3, 'Pongal', 'Breakfast', 'Vegetarian', 40, 4.4, 'Traditional pongal'),
(3, 'Sambar Rice', 'Lunch', 'Vegetarian', 55, 4.3, 'Sambar rice'),
(3, 'Tomato Rice', 'Lunch', 'Vegetarian', 50, 4.2, 'Tomato flavoured rice'),

-- Urban Bites
(4, 'Veg Burger', 'Snacks', 'Vegetarian', 60, 4.1, 'Vegetable burger'),
(4, 'Cheese Sandwich', 'Snacks', 'Vegetarian', 70, 4.4, 'Grilled cheese sandwich'),
(4, 'French Fries', 'Snacks', 'Vegetarian', 50, 4.0, 'Crispy potato fries'),
(4, 'Cold Coffee', 'Beverages', 'Vegetarian', 55, 4.5, 'Chilled coffee'),

-- Foodie Express
(5, 'Chicken Biryani', 'Lunch', 'Non-Vegetarian', 120, 4.7, 'Chicken biryani'),
(5, 'Egg Biryani', 'Lunch', 'Egg', 90, 4.4, 'Egg biryani'),
(5, 'Veg Biryani', 'Lunch', 'Vegetarian', 85, 4.3, 'Vegetable biryani'),
(5, 'Chicken 65', 'Snacks', 'Non-Vegetarian', 110, 4.6, 'Spicy fried chicken'),

-- Green Bowl Cafe
(6, 'Veg Salad', 'Lunch', 'Vegetarian', 65, 4.2, 'Fresh vegetable salad'),
(6, 'Paneer Rice Bowl', 'Lunch', 'Vegetarian', 80, 4.5, 'Rice with paneer'),
(6, 'Fruit Bowl', 'Snacks', 'Vegetarian', 50, 4.3, 'Fresh fruit bowl'),
(6, 'Fresh Lime Juice', 'Beverages', 'Vegetarian', 35, 4.4, 'Fresh lime juice'),

-- Royal Meals
(7, 'Special Veg Meals', 'Lunch', 'Vegetarian', 90, 4.5, 'Special vegetarian meals'),
(7, 'Chicken Meals', 'Lunch', 'Non-Vegetarian', 130, 4.6, 'Chicken curry with rice'),
(7, 'Chapati Curry', 'Dinner', 'Vegetarian', 65, 4.2, 'Chapati and curry'),
(7, 'Paneer Curry Rice', 'Dinner', 'Vegetarian', 85, 4.4, 'Paneer curry with rice'),

-- Dosa Street
(8, 'Onion Dosa', 'Breakfast', 'Vegetarian', 45, 4.5, 'Onion dosa'),
(8, 'Mysore Dosa', 'Breakfast', 'Vegetarian', 60, 4.6, 'Spicy Mysore dosa'),
(8, 'Uttapam', 'Breakfast', 'Vegetarian', 50, 4.3, 'Vegetable uttapam'),
(8, 'Poori Masala', 'Breakfast', 'Vegetarian', 55, 4.4, 'Poori with potato masala'),

-- Rice Bowl Kitchen
(9, 'Jeera Rice', 'Lunch', 'Vegetarian', 60, 4.2, 'Cumin flavoured rice'),
(9, 'Egg Rice', 'Lunch', 'Egg', 75, 4.3, 'Rice with egg'),
(9, 'Chicken Rice Bowl', 'Dinner', 'Non-Vegetarian', 110, 4.5, 'Chicken rice bowl'),
(9, 'Dal Rice', 'Lunch', 'Vegetarian', 50, 4.4, 'Rice with dal'),

-- Snack O Clock
(10, 'Samosa', 'Snacks', 'Vegetarian', 20, 4.3, 'Potato samosa'),
(10, 'Veg Puff', 'Snacks', 'Vegetarian', 25, 4.1, 'Vegetable puff'),
(10, 'Chocolate Milkshake', 'Beverages', 'Vegetarian', 65, 4.5, 'Chocolate milkshake'),
(10, 'Gulab Jamun', 'Desserts', 'Vegetarian', 35, 4.6, 'Indian sweet');


-- =====================================================
-- 15. INSERT SAMPLE OFFERS
-- =====================================================

INSERT INTO Offers
(offer_name, discount_percentage, minimum_order, valid_until)
VALUES
('Student Special', 10, 100, '2027-12-31'),
('Pocket Saver', 15, 150, '2027-12-31'),
('Breakfast Deal', 10, 50, '2027-12-31'),
('Lunch Saver', 12, 100, '2027-12-31'),
('Dinner Discount', 15, 120, '2027-12-31'),
('Weekend Treat', 20, 200, '2027-12-31');


-- =====================================================
-- 16. INSERT DEMO STUDENT
-- =====================================================

INSERT INTO Students
(student_name, email, password_hash, college_name, phone_number)
VALUES
('Demo Student', 'demo@swiggyPocket.com',
 NULL, 'ABC College', '9999999999');


-- =====================================================
-- 17. INITIALIZE REWARD ACCOUNT
-- =====================================================

INSERT INTO Order_Rewards
(student_id, completed_orders, free_order_available,
 total_rewards_redeemed)
SELECT student_id, 0, FALSE, 0
FROM Students
WHERE email = 'demo@swiggyPocket.com';


-- =====================================================
-- 18. INSERT WEEKLY BUDGET: RS.500
-- =====================================================

INSERT INTO Weekly_Budget
(student_id, week_start, week_end, total_budget)
SELECT
    student_id,
    CURDATE() - INTERVAL WEEKDAY(CURDATE()) DAY,
    CURDATE() - INTERVAL WEEKDAY(CURDATE()) DAY + INTERVAL 6 DAY,
    500.00
FROM Students
WHERE email = 'demo@swiggyPocket.com';


-- =====================================================
-- 19. INSERT SAMPLE FOOD PREFERENCE
-- =====================================================

INSERT INTO Food_Preferences
(student_id, food_type, preferred_category)
SELECT student_id, 'Vegetarian', 'Lunch'
FROM Students
WHERE email = 'demo@swiggyPocket.com';


-- =====================================================
-- 20. INSERT RS.150 SAMPLE SPENDING
-- =====================================================

INSERT INTO Expenses
(student_id, meal_id, expense_amount, expense_date, expense_note)
SELECT
    student_id,
    NULL,
    150.00,
    CURDATE(),
    'Sample weekly food spending'
FROM Students
WHERE email = 'demo@swiggyPocket.com';


-- =====================================================
-- 21. WEEKLY BUDGET TRACKER VIEW
-- =====================================================

CREATE VIEW Weekly_Budget_Status AS
SELECT
    S.student_id,
    S.student_name,
    W.week_start,
    W.week_end,
    W.total_budget,

    COALESCE(SUM(E.expense_amount), 0) AS total_spent,

    W.total_budget -
    COALESCE(SUM(E.expense_amount), 0)
    AS remaining_budget,

    ROUND(
        COALESCE(SUM(E.expense_amount), 0)
        / W.total_budget * 100, 2
    ) AS budget_used_percentage

FROM Students S

JOIN Weekly_Budget W
    ON S.student_id = W.student_id

LEFT JOIN Expenses E
    ON S.student_id = E.student_id
    AND E.expense_date BETWEEN W.week_start AND W.week_end

GROUP BY
    S.student_id,
    S.student_name,
    W.weekly_budget_id,
    W.week_start,
    W.week_end,
    W.total_budget;


-- =====================================================
-- 22. MEAL RECOMMENDATION VIEW
-- =====================================================

CREATE VIEW Meal_Recommendations AS
SELECT
    M.meal_id,
    R.restaurant_name,
    R.restaurant_rating,
    M.meal_name,
    M.category,
    M.food_type,
    M.price,
    M.meal_rating,
    R.delivery_time

FROM Meals M

JOIN Restaurants R
    ON M.restaurant_id = R.restaurant_id

WHERE M.is_available = TRUE
AND R.is_active = TRUE;


-- =====================================================
-- 23. SHOW STUDENT WEEKLY BUDGET
-- =====================================================

SELECT *
FROM Weekly_Budget_Status
WHERE student_id = 1;


-- =====================================================
-- 24. RECOMMEND 10 MOST AFFORDABLE MEALS
-- =====================================================

SELECT
    restaurant_name,
    restaurant_rating,
    meal_name,
    category,
    food_type,
    price,
    meal_rating,
    remaining_budget,
    remaining_budget - price AS balance_after_purchase

FROM (
    SELECT
        MR.*,
        WBS.remaining_budget

    FROM Meal_Recommendations MR

    CROSS JOIN Weekly_Budget_Status WBS

    WHERE WBS.student_id = 1
    AND WBS.remaining_budget >= MR.price

) AS Affordable_Meals

ORDER BY
    price ASC,
    meal_rating DESC,
    restaurant_rating DESC

LIMIT 10;


-- =====================================================
-- 25. RECOMMEND HIGH-RATED MEALS WITHIN BUDGET
-- =====================================================

SELECT
    restaurant_name,
    restaurant_rating,
    meal_name,
    price,
    meal_rating

FROM Meal_Recommendations

WHERE price <= (
    SELECT remaining_budget
    FROM Weekly_Budget_Status
    WHERE student_id = 1
)

AND meal_rating >= 4.3
AND restaurant_rating >= 4.0

ORDER BY
    meal_rating DESC,
    restaurant_rating DESC,
    price ASC

LIMIT 10;


-- =====================================================
-- 26. DISPLAY ALL MEALS UNDER RS.80
-- =====================================================

SELECT
    restaurant_name,
    restaurant_rating,
    meal_name,
    price,
    meal_rating

FROM Meal_Recommendations

WHERE price <= 80

ORDER BY price ASC;


-- =====================================================
-- 27. FINAL DATABASE VERIFICATION
-- =====================================================

SHOW TABLES;

SELECT COUNT(*) AS Total_Restaurants
FROM Restaurants;

SELECT COUNT(*) AS Total_Meals
FROM Meals;

SELECT * FROM Weekly_Budget_Status;

SELECT * FROM Meal_Recommendations;

SELECT * FROM Order_Rewards;

SELECT * FROM Orders;