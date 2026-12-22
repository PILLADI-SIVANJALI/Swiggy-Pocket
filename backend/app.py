import os
from dotenv import load_dotenv

load_dotenv()
from flask import Flask, jsonify, request, send_from_directory
import mysql.connector
from mysql.connector import IntegrityError
from datetime import date, timedelta
from decimal import Decimal, InvalidOperation
import os

# ==================================================
# 1. FLASK CONFIGURATION
# ==================================================

BASE_FOLDER = os.path.dirname(os.path.abspath(__file__))

FRONTEND_FOLDER = os.path.abspath(
    os.path.join(BASE_FOLDER, "..", "frontend")
)

app = Flask(
    __name__,
    static_folder=FRONTEND_FOLDER,
    static_url_path="/static"
)

STUDENT_ID = 1

# ==================================================
# 2. MYSQL DATABASE CONFIGURATION
# ==================================================
DB_CONFIG = {
    "host": os.getenv("DB_HOST", "localhost"),
    "user": os.getenv("DB_USER", "root"),
    "password": os.getenv("DB_PASSWORD"),
    "database": os.getenv("DB_NAME", "SwiggyPocket"),
    "port": int(os.getenv("DB_PORT", "3306"))
}


def get_connection():
    return mysql.connector.connect(**DB_CONFIG)


# ==================================================
# 3. HELPER FUNCTIONS
# ==================================================

def convert_decimal(data):
    if isinstance(data, list):
        return [convert_decimal(item) for item in data]

    if isinstance(data, dict):
        return {
            key: convert_decimal(value)
            for key, value in data.items()
        }

    if isinstance(data, Decimal):
        return float(data)

    if isinstance(data, date):
        return data.isoformat()

    return data


def get_week_dates():
    today = date.today()
    week_start = today - timedelta(days=today.weekday())
    week_end = week_start + timedelta(days=6)

    return week_start, week_end


def valid_student(student_id):
    return student_id == STUDENT_ID


def close_database(cursor, connection):
    if cursor:
        cursor.close()

    if connection and connection.is_connected():
        connection.close()


# ==================================================
# 4. HOME PAGE
# ==================================================

@app.route("/")
def home():
    return send_from_directory(FRONTEND_FOLDER, "index.html")


# ==================================================
# 5. DASHBOARD API
# ==================================================

@app.route("/api/dashboard/<int:student_id>", methods=["GET"])
def dashboard(student_id):

    if not valid_student(student_id):
        return jsonify({"error": "Invalid student"}), 403

    connection = None
    cursor = None

    try:
        connection = get_connection()
        cursor = connection.cursor(dictionary=True)

        week_start, week_end = get_week_dates()

        cursor.execute("""
            SELECT total_budget
            FROM Weekly_Budget
            WHERE student_id = %s
            AND week_start = %s
        """, (student_id, week_start))

        budget_result = cursor.fetchone()

        total_budget = (
            float(budget_result["total_budget"])
            if budget_result else 0
        )

        cursor.execute("""
            SELECT COALESCE(SUM(expense_amount), 0) AS total_spent
            FROM Expenses
            WHERE student_id = %s
            AND expense_date BETWEEN %s AND %s
        """, (student_id, week_start, week_end))

        expense_result = cursor.fetchone()

        total_spent = float(expense_result["total_spent"])
        remaining_budget = total_budget - total_spent

        percentage = (
            (total_spent / total_budget) * 100
            if total_budget > 0 else 0
        )

        return jsonify({
            "total_budget": total_budget,
            "total_spent": total_spent,
            "remaining_budget": remaining_budget,
            "budget_used_percentage": percentage,
            "week_start": week_start.isoformat(),
            "week_end": week_end.isoformat()
        })

    except mysql.connector.Error as error:
        return jsonify({"error": str(error)}), 500

    finally:
        close_database(cursor, connection)


# ==================================================
# 6. MEALS API
# ==================================================

@app.route("/api/meals", methods=["GET"])
def get_meals():

    connection = None
    cursor = None

    try:
        connection = get_connection()
        cursor = connection.cursor(dictionary=True)

        cursor.execute("""
            SELECT
                m.meal_id,
                m.meal_name,
                m.category,
                m.food_type,
                m.price,
                m.meal_rating,
                m.description,
                r.restaurant_name,
                r.restaurant_rating
            FROM Meals m
            JOIN Restaurants r
                ON m.restaurant_id = r.restaurant_id
            WHERE m.is_available = TRUE
            AND r.is_active = TRUE
            ORDER BY m.price ASC
        """)

        meals = cursor.fetchall()

        return jsonify(convert_decimal(meals))

    except mysql.connector.Error as error:
        return jsonify({"error": str(error)}), 500

    finally:
        close_database(cursor, connection)


# ==================================================
# 7. UPDATE WEEKLY BUDGET API
# ==================================================

@app.route("/api/budget", methods=["POST"])
def update_budget():

    connection = None
    cursor = None

    try:
        data = request.get_json(silent=True) or {}

        student_id = int(data.get("student_id", 0))
        total_budget = float(data.get("total_budget", 0))

        if not valid_student(student_id):
            return jsonify({"error": "Invalid student"}), 403

        if total_budget <= 0:
            return jsonify({
                "error": "Budget must be greater than zero"
            }), 400

        connection = get_connection()
        cursor = connection.cursor()

        week_start, week_end = get_week_dates()

        cursor.execute("""
            INSERT INTO Weekly_Budget
                (student_id, week_start, week_end, total_budget)
            VALUES (%s, %s, %s, %s)
            ON DUPLICATE KEY UPDATE
                total_budget = VALUES(total_budget),
                week_end = VALUES(week_end)
        """, (student_id, week_start, week_end, total_budget))

        connection.commit()

        return jsonify({
            "message": "Weekly budget updated successfully"
        })

    except (ValueError, TypeError):
        return jsonify({"error": "Enter a valid budget"}), 400

    except mysql.connector.Error as error:
        return jsonify({"error": str(error)}), 500

    finally:
        close_database(cursor, connection)


# ==================================================
# 8. ADD EXPENSE API
# ==================================================

@app.route("/api/expenses", methods=["POST"])
def add_expense():

    connection = None
    cursor = None

    try:
        data = request.get_json(silent=True) or {}

        student_id = int(data.get("student_id", 0))
        expense_amount = float(data.get("expense_amount", 0))
        expense_note = str(data.get("expense_note", "")).strip()

        if not valid_student(student_id):
            return jsonify({"error": "Invalid student"}), 403

        if expense_amount <= 0:
            return jsonify({
                "error": "Expense must be greater than zero"
            }), 400

        connection = get_connection()
        cursor = connection.cursor()

        cursor.execute("""
            INSERT INTO Expenses
                (student_id, meal_id, expense_amount,
                 expense_date, expense_note)
            VALUES (%s, NULL, %s, CURDATE(), %s)
        """, (student_id, expense_amount, expense_note))

        connection.commit()

        return jsonify({
            "message": "Expense added successfully",
            "expense_id": cursor.lastrowid
        })

    except (ValueError, TypeError):
        return jsonify({
            "error": "Enter a valid expense amount"
        }), 400

    except mysql.connector.Error as error:
        return jsonify({"error": str(error)}), 500

    finally:
        close_database(cursor, connection)


# ==================================================
# 9. STUDENT PROFILE - GET API
# ==================================================

@app.route("/api/profile/<int:student_id>", methods=["GET"])
def get_profile(student_id):

    if not valid_student(student_id):
        return jsonify({"error": "Invalid student"}), 403

    connection = None
    cursor = None

    try:
        connection = get_connection()
        cursor = connection.cursor(dictionary=True)

        cursor.execute("""
            SELECT
                student_id,
                student_name,
                email,
                college_name,
                phone_number,
                created_at
            FROM Students
            WHERE student_id = %s
        """, (student_id,))

        profile = cursor.fetchone()

        if not profile:
            return jsonify({"error": "Student not found"}), 404

        return jsonify(convert_decimal(profile))

    except mysql.connector.Error as error:
        return jsonify({"error": str(error)}), 500

    finally:
        close_database(cursor, connection)


# ==================================================
# 10. STUDENT PROFILE - UPDATE API
# ==================================================

@app.route("/api/profile/<int:student_id>", methods=["PUT"])
def update_profile(student_id):

    if not valid_student(student_id):
        return jsonify({"error": "Invalid student"}), 403

    connection = None
    cursor = None

    try:
        data = request.get_json(silent=True) or {}

        student_name = str(data.get("student_name", "")).strip()
        email = str(data.get("email", "")).strip()
        college_name = str(data.get("college_name", "")).strip()
        phone_number = str(data.get("phone_number", "")).strip()

        if not all([
            student_name,
            email,
            college_name,
            phone_number
        ]):
            return jsonify({
                "error": "All profile fields are required"
            }), 400

        if "@" not in email:
            return jsonify({"error": "Enter a valid email"}), 400

        connection = get_connection()
        cursor = connection.cursor()

        cursor.execute("""
            UPDATE Students
            SET
                student_name = %s,
                email = %s,
                college_name = %s,
                phone_number = %s
            WHERE student_id = %s
        """, (
            student_name,
            email,
            college_name,
            phone_number,
            student_id
        ))

        if cursor.rowcount == 0:
            cursor.execute("""
                SELECT student_id
                FROM Students
                WHERE student_id = %s
            """, (student_id,))

            if not cursor.fetchone():
                return jsonify({
                    "error": "Student not found"
                }), 404

        connection.commit()

        return jsonify({
            "message": "Profile updated successfully"
        })

    except IntegrityError:
        if connection:
            connection.rollback()

        return jsonify({
            "error": "This email is already registered"
        }), 409

    except mysql.connector.Error as error:
        if connection:
            connection.rollback()

        return jsonify({"error": str(error)}), 500

    finally:
        close_database(cursor, connection)


# ==================================================
# 11. EXPENSE HISTORY - GET API
# ==================================================

@app.route("/api/expenses/<int:student_id>", methods=["GET"])
def get_expense_history(student_id):

    if not valid_student(student_id):
        return jsonify({"error": "Invalid student"}), 403

    connection = None
    cursor = None

    try:
        connection = get_connection()
        cursor = connection.cursor(dictionary=True)

        start_date = request.args.get("start_date")
        end_date = request.args.get("end_date")

        query = """
            SELECT
                expense_id,
                expense_amount,
                expense_date,
                expense_note
            FROM Expenses
            WHERE student_id = %s
        """

        params = [student_id]

        if start_date:
            query += " AND expense_date >= %s"
            params.append(start_date)

        if end_date:
            query += " AND expense_date <= %s"
            params.append(end_date)

        query += " ORDER BY expense_date DESC, expense_id DESC"

        cursor.execute(query, tuple(params))

        expenses = cursor.fetchall()

        total = sum(
            float(item["expense_amount"])
            for item in expenses
        )

        return jsonify({
            "expenses": convert_decimal(expenses),
            "total_expenses": total,
            "count": len(expenses)
        })

    except mysql.connector.Error as error:
        return jsonify({"error": str(error)}), 500

    finally:
        close_database(cursor, connection)


# ==================================================
# 12. DELETE EXPENSE API
# ==================================================

@app.route("/api/expenses/<int:expense_id>", methods=["DELETE"])
def delete_expense(expense_id):

    connection = None
    cursor = None

    try:
        connection = get_connection()
        cursor = connection.cursor()

        cursor.execute("""
            DELETE FROM Expenses
            WHERE expense_id = %s
            AND student_id = %s
        """, (expense_id, STUDENT_ID))

        if cursor.rowcount == 0:
            return jsonify({
                "error": "Expense not found"
            }), 404

        connection.commit()

        return jsonify({
            "message": "Expense deleted successfully"
        })

    except mysql.connector.Error as error:
        if connection:
            connection.rollback()

        return jsonify({"error": str(error)}), 500

    finally:
        close_database(cursor, connection)


# ==================================================
# 13. REWARD STATUS API
# ==================================================

@app.route("/api/rewards/<int:student_id>", methods=["GET"])
def get_rewards(student_id):

    if not valid_student(student_id):
        return jsonify({"error": "Invalid student"}), 403

    connection = None
    cursor = None

    try:
        connection = get_connection()
        cursor = connection.cursor(dictionary=True)

        cursor.execute("""
            SELECT
                reward_id,
                student_id,
                completed_orders,
                free_order_available,
                total_rewards_redeemed
            FROM Order_Rewards
            WHERE student_id = %s
        """, (student_id,))

        reward = cursor.fetchone()

        if not reward:
            return jsonify({
                "completed_orders": 0,
                "orders_remaining": 5,
                "free_order_available": False,
                "total_rewards_redeemed": 0
            })

        completed = int(reward["completed_orders"])

        return jsonify({
            "completed_orders": completed,
            "orders_remaining": max(0, 5 - completed),
            "free_order_available": bool(
                reward["free_order_available"]
            ),
            "total_rewards_redeemed": int(
                reward["total_rewards_redeemed"]
            )
        })

    except mysql.connector.Error as error:
        return jsonify({"error": str(error)}), 500

    finally:
        close_database(cursor, connection)


# ==================================================
# 14. COMPLETE ORDER AND REDEEM REWARD API
# ==================================================

@app.route("/api/orders/complete", methods=["POST"])
def complete_order():

    connection = None
    cursor = None

    try:
        data = request.get_json(silent=True) or {}

        student_id = int(data.get("student_id", 0))
        meal_id = int(data.get("meal_id", 0))
        reward_requested = data.get("use_reward", False)

        if not valid_student(student_id):
            return jsonify({"error": "Invalid student"}), 403

        if meal_id <= 0:
            return jsonify({"error": "Select a valid meal"}), 400

        if not isinstance(reward_requested, bool):
            return jsonify({
                "error": "Invalid reward selection"
            }), 400

        connection = get_connection()
        cursor = connection.cursor(dictionary=True)

        # Check selected meal
        cursor.execute("""
            SELECT meal_id, meal_name, price
            FROM Meals
            WHERE meal_id = %s
            AND is_available = TRUE
        """, (meal_id,))

        meal = cursor.fetchone()

        if not meal:
            return jsonify({"error": "Meal not found"}), 404

        meal_price = Decimal(str(meal["price"]))

        # Lock reward record to prevent simultaneous redemption
        cursor.execute("""
            SELECT
                reward_id,
                completed_orders,
                free_order_available,
                total_rewards_redeemed
            FROM Order_Rewards
            WHERE student_id = %s
            FOR UPDATE
        """, (student_id,))

        reward = cursor.fetchone()

        if not reward:
            cursor.execute("""
                INSERT INTO Order_Rewards
                    (student_id, completed_orders,
                     free_order_available, total_rewards_redeemed)
                VALUES (%s, 0, FALSE, 0)
            """, (student_id,))

            cursor.execute("""
                SELECT
                    reward_id,
                    completed_orders,
                    free_order_available,
                    total_rewards_redeemed
                FROM Order_Rewards
                WHERE student_id = %s
                FOR UPDATE
            """, (student_id,))

            reward = cursor.fetchone()

        completed_orders = int(reward["completed_orders"])
        reward_available = bool(reward["free_order_available"])

        # Decide discount
        if reward_requested and not reward_available:
            connection.rollback()

            return jsonify({
                "error": "You have not unlocked the reward yet"
            }), 400

        if reward_requested:
            discount = min(meal_price, Decimal("100.00"))
            amount_paid = meal_price - discount
        else:
            discount = Decimal("0.00")
            amount_paid = meal_price

        # Record confirmed order
        cursor.execute("""
            INSERT INTO Orders
                (student_id, meal_id, meal_price,
                 amount_paid, reward_used, order_date)
            VALUES (%s, %s, %s, %s, %s, NOW())
        """, (
            student_id,
            meal_id,
            meal_price,
            amount_paid,
            reward_requested
        ))

        order_id = cursor.lastrowid

        # Add actual payment to expense history
        cursor.execute("""
            INSERT INTO Expenses
                (student_id, meal_id, expense_amount,
                 expense_date, expense_note)
            VALUES (%s, %s, %s, CURDATE(), %s)
        """, (
            student_id,
            meal_id,
            amount_paid,
            f"Order #{order_id}: {meal['meal_name']}"
        ))

        if reward_requested:

            # Redeeming reward resets the progress
            cursor.execute("""
                UPDATE Order_Rewards
                SET
                    completed_orders = 0,
                    free_order_available = FALSE,
                    total_rewards_redeemed =
                        total_rewards_redeemed + 1
                WHERE student_id = %s
            """, (student_id,))

            message = "Reward successfully redeemed!"

        else:

            # Count this confirmed paid order
            new_count = min(completed_orders + 1, 5)

            reward_unlocked = new_count >= 5

            cursor.execute("""
                UPDATE Order_Rewards
                SET
                    completed_orders = %s,
                    free_order_available = %s
                WHERE student_id = %s
            """, (
                new_count,
                reward_unlocked,
                student_id
            ))

            if reward_unlocked:
                message = "Congratulations! Your ₹100 reward is unlocked!"
            else:
                message = "Order confirmed successfully!"

        connection.commit()

        return jsonify({
            "message": message,
            "order_id": order_id,
            "meal_name": meal["meal_name"],
            "meal_price": float(meal_price),
            "discount": float(discount),
            "amount_paid": float(amount_paid),
            "reward_used": reward_requested,
            "completed_orders": (
                0 if reward_requested else new_count
            ),
            "free_order_available": (
                False if reward_requested else reward_unlocked
            )
        })

    except (ValueError, TypeError, InvalidOperation):
        if connection:
            connection.rollback()

        return jsonify({
            "error": "Invalid order details"
        }), 400

    except mysql.connector.Error as error:
        if connection:
            connection.rollback()

        return jsonify({"error": str(error)}), 500

    finally:
        close_database(cursor, connection)


# ==================================================
# 15. RUN WEBSITE
# ==================================================

if __name__ == "__main__":
    app.run(
        debug=True,
        host="127.0.0.1",
        port=5000
    )
