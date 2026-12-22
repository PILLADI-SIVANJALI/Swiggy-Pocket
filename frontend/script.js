
// ============================================
// 1. STUDENT INFORMATION
// ============================================

const STUDENT_ID = 1;

let remainingBudget = 0;
let allMeals = [];
let allExpenses = [];


// ============================================
// 2. HELPER FUNCTIONS
// ============================================

function formatMoney(amount) {
    return "₹" + Number(amount || 0).toFixed(2);
}

function escapeHTML(value) {
    return String(value ?? "").replace(/[&<>"']/g, function (char) {
        return {
            "&": "&amp;",
            "<": "&lt;",
            ">": "&gt;",
            '"': "&quot;",
            "'": "&#39;"
        }[char];
    });
}

async function getJSON(url, options = {}) {
    const response = await fetch(url, options);
    const data = await response.json();

    if (!response.ok) {
        throw new Error(data.error || "Something went wrong");
    }

    return data;
}


// ============================================
// 3. LOAD DASHBOARD
// ============================================

async function loadDashboard() {

    try {
        const data = await getJSON(
            `/api/dashboard/${STUDENT_ID}`
        );

        remainingBudget = Number(data.remaining_budget);

        document.getElementById("totalBudget").textContent =
            formatMoney(data.total_budget);

        document.getElementById("totalSpent").textContent =
            formatMoney(data.total_spent);

        document.getElementById("remainingBudget").textContent =
            formatMoney(data.remaining_budget);

        const percentage = Math.min(
            100,
            Math.max(0, Number(data.budget_used_percentage))
        );

        document.getElementById("budgetPercentage").textContent =
            percentage.toFixed(1) + "%";

        document.getElementById("progressFill").style.width =
            percentage + "%";

        document.getElementById("budgetAmount").value =
            data.total_budget;

    } catch (error) {
        alert("Dashboard error: " + error.message);
    }
}


// ============================================
// 4. LOAD MEALS
// ============================================

async function loadMeals() {

    try {
        const data = await getJSON("/api/meals");

        allMeals = data;

        displayMeals();

    } catch (error) {

        document.getElementById("foodGrid").textContent =
            "Unable to load meals: " + error.message;
    }
}


// ============================================
// 5. DISPLAY MEALS
// ============================================

function displayMeals() {

    const search = document
        .getElementById("searchInput")
        .value
        .toLowerCase()
        .trim();

    const affordableMeals = allMeals

        .filter(meal =>
            Number(meal.price) <= remainingBudget
        )

        .filter(meal =>
            meal.meal_name.toLowerCase().includes(search) ||
            meal.restaurant_name.toLowerCase().includes(search) ||
            meal.category.toLowerCase().includes(search)
        )

        .sort((a, b) =>
            Number(a.price) - Number(b.price)
        )

        .slice(0, 30);

    const foodGrid = document.getElementById("foodGrid");
    const message = document.getElementById("mealMessage");

    foodGrid.innerHTML = "";

    if (affordableMeals.length === 0) {

        message.textContent =
            "No meals found within your remaining budget.";

        return;
    }

    message.textContent =
        `Showing ${affordableMeals.length} affordable meal options.`;

    affordableMeals.forEach(meal => {

        const balance =
            remainingBudget - Number(meal.price);

        const card = document.createElement("div");

        card.className = "food-card";

        card.innerHTML = `
            <div class="food-icon">🍽️</div>

            <h3>${escapeHTML(meal.meal_name)}</h3>

            <p class="restaurant-name">
                ${escapeHTML(meal.restaurant_name)}
            </p>

            <p class="restaurant-name">
                ${escapeHTML(meal.category)} ·
                ${escapeHTML(meal.food_type)}
            </p>

            <p class="food-price">
                ${formatMoney(meal.price)}
            </p>

            <div class="ratings">
                <span>
                    ⭐ Meal: ${Number(meal.meal_rating).toFixed(1)}
                </span>

                <span>
                    ⭐ Restaurant:
                    ${Number(meal.restaurant_rating).toFixed(1)}
                </span>
            </div>

            <div class="balance-after">
                Balance after purchase: ${formatMoney(balance)}
            </div>

            <button
                type="button"
                class="order-btn"
                onclick="placeOrder(${Number(meal.meal_id)})">

                <i class="fa-solid fa-bag-shopping"></i>
                Order Now

            </button>
        `;

        foodGrid.appendChild(card);

    });
}


// ============================================
// 6. UPDATE WEEKLY BUDGET
// ============================================

document.getElementById("budgetForm")
    .addEventListener("submit", async function (event) {

        event.preventDefault();

        const amount = Number(
            document.getElementById("budgetAmount").value
        );

        if (amount <= 0 || !Number.isFinite(amount)) {
            alert("Enter a valid budget.");
            return;
        }

        try {

            await getJSON("/api/budget", {

                method: "POST",

                headers: {
                    "Content-Type": "application/json"
                },

                body: JSON.stringify({
                    student_id: STUDENT_ID,
                    total_budget: amount
                })

            });

            alert("Weekly budget updated successfully!");

            await loadDashboard();

            displayMeals();

        } catch (error) {

            alert(error.message);
        }

    });


// ============================================
// 7. ADD NEW EXPENSE
// ============================================

document.getElementById("expenseForm")
    .addEventListener("submit", async function (event) {

        event.preventDefault();

        const amount = Number(
            document.getElementById("expenseAmount").value
        );

        const note = document
            .getElementById("expenseNote")
            .value
            .trim();

        if (amount <= 0 || !Number.isFinite(amount)) {

            alert("Enter a valid expense amount.");

            return;
        }

        try {

            await getJSON("/api/expenses", {

                method: "POST",

                headers: {
                    "Content-Type": "application/json"
                },

                body: JSON.stringify({
                    student_id: STUDENT_ID,
                    expense_amount: amount,
                    expense_note: note
                })

            });

            alert("Expense added successfully!");

            document.getElementById("expenseForm").reset();

            await loadDashboard();

            await loadExpenseHistory();

            displayMeals();

        } catch (error) {

            alert(error.message);
        }

    });


// ============================================
// 8. LOAD STUDENT PROFILE
// ============================================

async function loadProfile() {

    try {

        const data = await getJSON(
            `/api/profile/${STUDENT_ID}`
        );

        document.getElementById("profileName").value =
            data.student_name || "";

        document.getElementById("profileEmail").value =
            data.email || "";

        document.getElementById("profileCollege").value =
            data.college_name || "";

        document.getElementById("profilePhone").value =
            data.phone_number || "";

        document.getElementById("profileDisplayName").textContent =
            data.student_name || "Student";

        document.getElementById("profileDisplayEmail").textContent =
            data.email || "";

        document.getElementById("profileCreatedAt").textContent =
            data.created_at
                ? new Date(data.created_at).toLocaleDateString("en-IN")
                : "Not available";

    } catch (error) {

        alert("Profile error: " + error.message);
    }
}


// ============================================
// 9. UPDATE STUDENT PROFILE
// ============================================

document.getElementById("profileForm")
    .addEventListener("submit", async function (event) {

        event.preventDefault();

        const profileData = {

            student_name:
                document.getElementById("profileName").value.trim(),

            email:
                document.getElementById("profileEmail").value.trim(),

            college_name:
                document.getElementById("profileCollege").value.trim(),

            phone_number:
                document.getElementById("profilePhone").value.trim()

        };

        try {

            await getJSON(
                `/api/profile/${STUDENT_ID}`,
                {
                    method: "PUT",

                    headers: {
                        "Content-Type": "application/json"
                    },

                    body: JSON.stringify(profileData)
                }
            );

            alert("Profile updated successfully!");

            await loadProfile();

        } catch (error) {

            alert("Profile update failed: " + error.message);
        }

    });


// ============================================
// 10. LOAD EXPENSE HISTORY
// ============================================

async function loadExpenseHistory(startDate = "", endDate = "") {

    try {

        let url = `/api/expenses/${STUDENT_ID}`;

        const params = new URLSearchParams();

        if (startDate) {
            params.append("start_date", startDate);
        }

        if (endDate) {
            params.append("end_date", endDate);
        }

        if (params.toString()) {
            url += "?" + params.toString();
        }

        const data = await getJSON(url);

        allExpenses = data.expenses;

        displayExpenseHistory(allExpenses);

        document.getElementById("historyTotal").textContent =
            formatMoney(data.total_expenses);

        document.getElementById("historyCount").textContent =
            data.count;

    } catch (error) {

        document.getElementById("expenseHistoryBody").innerHTML =
            `<tr><td colspan="4">${escapeHTML(error.message)}</td></tr>`;

    }
}


// ============================================
// 11. DISPLAY EXPENSE HISTORY
// ============================================

function displayExpenseHistory(expenses) {

    const tbody = document.getElementById("expenseHistoryBody");

    tbody.innerHTML = "";

    if (!expenses || expenses.length === 0) {

        tbody.innerHTML = `
            <tr>
                <td colspan="4">
                    No expenses found.
                </td>
            </tr>
        `;

        return;
    }

    expenses.forEach(expense => {

        const row = document.createElement("tr");

        const formattedDate = new Date(
            expense.expense_date + "T00:00:00"
        ).toLocaleDateString("en-IN");

        row.innerHTML = `

            <td>${escapeHTML(formattedDate)}</td>

            <td>
                ${escapeHTML(expense.expense_note || "General Expense")}
            </td>

            <td>${formatMoney(expense.expense_amount)}</td>

            <td>
                <button
                    class="delete-btn"
                    type="button"
                    onclick="deleteExpense(${Number(expense.expense_id)})">

                    <i class="fa-solid fa-trash"></i>
                    Delete

                </button>
            </td>

        `;

        tbody.appendChild(row);

    });

}


// ============================================
// 12. DELETE EXPENSE
// ============================================

async function deleteExpense(expenseId) {

    const confirmDelete = confirm(
        "Are you sure you want to delete this expense?"
    );

    if (!confirmDelete) {
        return;
    }

    try {

        await getJSON(
            `/api/expenses/${expenseId}`,
            {
                method: "DELETE"
            }
        );

        alert("Expense deleted successfully!");

        await loadExpenseHistory();

        await loadDashboard();

        displayMeals();

    } catch (error) {

        alert("Delete failed: " + error.message);
    }

}


// ============================================
// 13. FILTER EXPENSES BY DATE
// ============================================

document.getElementById("filterExpenses")
    .addEventListener("click", async function () {

        const startDate =
            document.getElementById("startDate").value;

        const endDate =
            document.getElementById("endDate").value;

        if (startDate && endDate && startDate > endDate) {

            alert("Start date cannot be after end date.");

            return;
        }

        await loadExpenseHistory(startDate, endDate);

    });


// ============================================
// 14. CLEAR DATE FILTER
// ============================================

document.getElementById("clearFilter")
    .addEventListener("click", async function () {

        document.getElementById("startDate").value = "";

        document.getElementById("endDate").value = "";

        await loadExpenseHistory();

    });


// ============================================
// 15. SEARCH MEALS
// ============================================

document.getElementById("searchInput")
    .addEventListener("input", displayMeals);


// ============================================
// 16. LOAD REWARD INFORMATION
// ============================================

async function loadRewards() {

    try {

        const data = await getJSON(
            `/api/rewards/${STUDENT_ID}`
        );

        const completedOrders =
            Number(data.completed_orders || 0);

        const rewardAvailable =
            Boolean(data.free_order_available);

        const totalRedeemed =
            Number(data.total_rewards_redeemed || 0);

        const progress = rewardAvailable
            ? 100
            : Math.min(100, (completedOrders / 5) * 100);

        document.getElementById("rewardOrdersCount").textContent =
            `${completedOrders} / 5 Orders`;

        document.getElementById("rewardProgressFill").style.width =
            progress + "%";

        document.getElementById("totalRewardsRedeemed").textContent =
            totalRedeemed;

        const rewardStatus =
            document.getElementById("rewardStatus");

        const rewardProgressText =
            document.getElementById("rewardProgressText");

        const rewardRedeemInfo =
            document.getElementById("rewardRedeemInfo");

        if (rewardAvailable) {

            rewardStatus.textContent =
                "🎉 Reward Unlocked!";

            rewardStatus.classList.add("unlocked");

            rewardProgressText.textContent =
                "Congratulations! Your ₹100 reward is ready.";

            rewardRedeemInfo.textContent =
                "Use your reward on your next meal order.";

        } else {

            const ordersLeft = 5 - completedOrders;

            rewardStatus.textContent =
                "Keep Ordering!";

            rewardStatus.classList.remove("unlocked");

            rewardProgressText.textContent =
                `Complete ${ordersLeft} more paid order(s) to unlock your reward!`;

            rewardRedeemInfo.textContent =
                "Your ₹100 reward will unlock after 5 confirmed paid orders.";

        }

    } catch (error) {

        console.error("Reward loading error:", error.message);
    }
}


// ============================================
// 17. PLACE FOOD ORDER
// ============================================

async function placeOrder(mealId) {

    const meal = allMeals.find(
        item => Number(item.meal_id) === Number(mealId)
    );

    if (!meal) {

        alert("Meal not found.");

        return;
    }

    const mealPrice = Number(meal.price);

    let useReward = false;

    try {

        const rewardData = await getJSON(
            `/api/rewards/${STUDENT_ID}`
        );

        if (rewardData.free_order_available) {

            useReward = confirm(
                `Congratulations! Your ₹100 reward is unlocked!\n\n` +
                `Meal: ${meal.meal_name}\n` +
                `Meal price: ${formatMoney(mealPrice)}\n\n` +
                `Do you want to use your reward for this order?`
            );

        }

        const discount = useReward
            ? Math.min(mealPrice, 100)
            : 0;

        const amountToPay = mealPrice - discount;

        const confirmation = confirm(

            `Confirm your order?\n\n` +

            `Meal: ${meal.meal_name}\n` +

            `Restaurant: ${meal.restaurant_name}\n` +

            `Original price: ${formatMoney(mealPrice)}\n` +

            `Reward discount: ${formatMoney(discount)}\n` +

            `Amount to pay: ${formatMoney(amountToPay)}\n\n` +

            `Press OK to confirm this demo order.`

        );

        if (!confirmation) {
            return;
        }

        const result = await getJSON(
            "/api/orders/complete",
            {
                method: "POST",

                headers: {
                    "Content-Type": "application/json"
                },

                body: JSON.stringify({

                    student_id: STUDENT_ID,

                    meal_id: mealId,

                    use_reward: useReward

                })
            }
        );

        alert(
            result.message ||
            "Your order has been confirmed successfully!"
        );

        await loadDashboard();

        await loadExpenseHistory();

        await loadRewards();

        displayMeals();

    } catch (error) {

        alert("Order failed: " + error.message);
    }

}


// ============================================
// 18. START WEBSITE
// ============================================

async function startWebsite() {

    await loadDashboard();

    await loadMeals();

    await loadProfile();

    await loadExpenseHistory();

    await loadRewards();

}


// Start everything

startWebsite();
