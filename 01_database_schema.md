# Database Schema (Production)

CREATE TABLE products(
 id INTEGER PRIMARY KEY,
 name TEXT NOT NULL,
 selling_price REAL NOT NULL,
 cost_price REAL NOT NULL,
 stock INTEGER NOT NULL CHECK(stock>=0)
);

CREATE INDEX idx_products_name ON products(name);

CREATE TABLE sales(
 id INTEGER PRIMARY KEY,
 total REAL NOT NULL,
 profit REAL NOT NULL,
 created_at TEXT NOT NULL
);

CREATE INDEX idx_sales_date ON sales(created_at);

CREATE TRIGGER stock_update AFTER INSERT ON sale_items
BEGIN
 UPDATE products SET stock = stock - NEW.quantity WHERE id = NEW.product_id;
END;
