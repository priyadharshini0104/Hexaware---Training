CREATE NONCLUSTERED INDEX IX_Transactions_Account_Date
ON transactions (account_id, txn_date)
INCLUDE (amount, txn_type, balance_after);

CREATE CLUSTERED INDEX IX_FlightSeats_Flight_Date_Seat
ON flight_seats (flight_id, flight_date, seat_number);

CREATE NONCLUSTERED INDEX IX_FlightSeats_Available_Lookup
ON flight_seats (flight_id, flight_date, is_available)
INCLUDE (seat_number);

CREATE NONCLUSTERED INDEX IX_Orders_Customer_Date
ON orders (customer_id, order_date)
INCLUDE (status, total_amount);

CREATE NONCLUSTERED INDEX IX_Inventory_Category_Stock
ON inventory (category_id, stock_qty)
INCLUDE (product_id, product_name);