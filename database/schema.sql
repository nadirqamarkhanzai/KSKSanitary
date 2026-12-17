CREATE DATABASE IF NOT EXISTS ksk_sanitary CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ksk_sanitary;

CREATE TABLE roles (id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(50) UNIQUE NOT NULL, description VARCHAR(255));
CREATE TABLE permissions (id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(100) UNIQUE NOT NULL);
CREATE TABLE users (
 id INT AUTO_INCREMENT PRIMARY KEY, role VARCHAR(30) NOT NULL DEFAULT 'retail',
 first_name VARCHAR(100), last_name VARCHAR(100), email VARCHAR(190) UNIQUE NOT NULL,
 mobile VARCHAR(30), password_hash VARCHAR(255) NOT NULL, status VARCHAR(30) DEFAULT 'active',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 INDEX idx_users_role (role), INDEX idx_users_mobile (mobile)
);
CREATE TABLE user_roles (user_id INT, role_id INT, PRIMARY KEY(user_id, role_id), FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE);
CREATE TABLE role_permissions (role_id INT, permission_id INT, PRIMARY KEY(role_id, permission_id), FOREIGN KEY(role_id) REFERENCES roles(id) ON DELETE CASCADE, FOREIGN KEY(permission_id) REFERENCES permissions(id) ON DELETE CASCADE);

CREATE TABLE customer_addresses (
 id INT AUTO_INCREMENT PRIMARY KEY, user_id INT NOT NULL, label VARCHAR(50), address TEXT, city VARCHAR(100),
 province VARCHAR(100), postal_code VARCHAR(20), is_default BOOLEAN DEFAULT FALSE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE TABLE wholesale_accounts (
 id INT AUTO_INCREMENT PRIMARY KEY, user_id INT UNIQUE NOT NULL, business_name VARCHAR(255), owner_name VARCHAR(100),
 contact_person VARCHAR(100), whatsapp VARCHAR(30), ntn VARCHAR(50), business_type VARCHAR(50), address TEXT,
 city VARCHAR(100), status VARCHAR(30) DEFAULT 'pending', credit_limit DECIMAL(12,2) DEFAULT 0,
 credit_enabled BOOLEAN DEFAULT FALSE, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 INDEX idx_wholesale_status(status)
);
CREATE TABLE categories (id INT AUTO_INCREMENT PRIMARY KEY, parent_id INT NULL, name VARCHAR(120) NOT NULL, slug VARCHAR(160) UNIQUE,
 image_url VARCHAR(255), sort_order INT DEFAULT 0, is_active BOOLEAN DEFAULT TRUE,
 FOREIGN KEY(parent_id) REFERENCES categories(id) ON DELETE SET NULL
);
CREATE TABLE brands (id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(120) NOT NULL, slug VARCHAR(160) UNIQUE,
 logo_url VARCHAR(255), is_active BOOLEAN DEFAULT TRUE);
CREATE TABLE products (
 id INT AUTO_INCREMENT PRIMARY KEY, category_id INT, brand_id INT, name VARCHAR(255) NOT NULL, slug VARCHAR(255) UNIQUE,
 sku VARCHAR(100) UNIQUE NOT NULL, short_description TEXT, description TEXT, specifications JSON,
 retail_price DECIMAL(12,2) NOT NULL, cost_price DECIMAL(12,2) DEFAULT 0, sale_price DECIMAL(12,2),
 material VARCHAR(100), color VARCHAR(100), size VARCHAR(100), is_featured BOOLEAN DEFAULT FALSE,
 is_active BOOLEAN DEFAULT TRUE, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 FOREIGN KEY(category_id) REFERENCES categories(id), FOREIGN KEY(brand_id) REFERENCES brands(id),
 INDEX idx_product_category(category_id), INDEX idx_product_brand(brand_id)
);
CREATE TABLE product_images (id INT AUTO_INCREMENT PRIMARY KEY, product_id INT NOT NULL, image_url VARCHAR(255), alt_text VARCHAR(255),
 is_primary BOOLEAN DEFAULT FALSE, sort_order INT DEFAULT 0, FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE);
CREATE TABLE product_variants (id INT AUTO_INCREMENT PRIMARY KEY, product_id INT NOT NULL, name VARCHAR(100), sku VARCHAR(100),
 retail_price DECIMAL(12,2), stock_quantity INT DEFAULT 0, FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE);
CREATE TABLE price_groups (id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(100) UNIQUE NOT NULL, discount_percent DECIMAL(5,2) DEFAULT 0);
CREATE TABLE product_prices (id INT AUTO_INCREMENT PRIMARY KEY, product_id INT NOT NULL, price_group_id INT NOT NULL,
 price DECIMAL(12,2) NOT NULL, UNIQUE(product_id,price_group_id), FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE,
 FOREIGN KEY(price_group_id) REFERENCES price_groups(id) ON DELETE CASCADE);
CREATE TABLE quantity_price_tiers (id INT AUTO_INCREMENT PRIMARY KEY, product_id INT NOT NULL, price_group_id INT,
 min_quantity INT NOT NULL, max_quantity INT, price DECIMAL(12,2) NOT NULL,
 FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE);

CREATE TABLE warehouses (id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(120), address TEXT, city VARCHAR(100),
 is_primary BOOLEAN DEFAULT FALSE);
CREATE TABLE inventory (id INT AUTO_INCREMENT PRIMARY KEY, product_id INT NOT NULL, warehouse_id INT NOT NULL,
 quantity INT DEFAULT 0, reserved_quantity INT DEFAULT 0, low_stock_level INT DEFAULT 5,
 UNIQUE(product_id,warehouse_id), FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE,
 FOREIGN KEY(warehouse_id) REFERENCES warehouses(id) ON DELETE CASCADE);
CREATE TABLE stock_movements (id INT AUTO_INCREMENT PRIMARY KEY, product_id INT NOT NULL, warehouse_id INT NOT NULL,
 movement_type VARCHAR(30), quantity INT, reference_type VARCHAR(50), reference_id INT,
 note TEXT, created_by INT, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(product_id) REFERENCES products(id), FOREIGN KEY(warehouse_id) REFERENCES warehouses(id));

CREATE TABLE suppliers (id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(180), company VARCHAR(180), contact_person VARCHAR(100),
 mobile VARCHAR(30), email VARCHAR(190), address TEXT, city VARCHAR(100), ntn VARCHAR(50), payment_terms VARCHAR(100));
CREATE TABLE purchase_orders (
 id INT AUTO_INCREMENT PRIMARY KEY, supplier_id INT NOT NULL, po_number VARCHAR(50) UNIQUE, status VARCHAR(30),
 total DECIMAL(12,2), created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, FOREIGN KEY(supplier_id) REFERENCES suppliers(id)
);
CREATE TABLE purchase_items (id INT AUTO_INCREMENT PRIMARY KEY, purchase_order_id INT NOT NULL, product_id INT NOT NULL,
 quantity INT, unit_cost DECIMAL(12,2), total DECIMAL(12,2),
 FOREIGN KEY(purchase_order_id) REFERENCES purchase_orders(id) ON DELETE CASCADE, FOREIGN KEY(product_id) REFERENCES products(id));

CREATE TABLE carts (id INT AUTO_INCREMENT PRIMARY KEY, user_id INT, session_key VARCHAR(100), created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE);
CREATE TABLE cart_items (id INT AUTO_INCREMENT PRIMARY KEY, cart_id INT NOT NULL, product_id INT NOT NULL, quantity INT NOT NULL,
 FOREIGN KEY(cart_id) REFERENCES carts(id) ON DELETE CASCADE, FOREIGN KEY(product_id) REFERENCES products(id));
CREATE TABLE wishlists (id INT AUTO_INCREMENT PRIMARY KEY, user_id INT NOT NULL, product_id INT NOT NULL,
 UNIQUE(user_id,product_id), FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE, FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE);
CREATE TABLE sales_orders (
 id INT AUTO_INCREMENT PRIMARY KEY, order_number VARCHAR(100) UNIQUE, user_id INT, wholesale_account_id INT,
 order_type VARCHAR(20), status VARCHAR(30), payment_status VARCHAR(30), payment_method VARCHAR(30),
 billing_address TEXT, shipping_address TEXT, subtotal DECIMAL(12,2), shipping_total DECIMAL(12,2) DEFAULT 0,
 discount_total DECIMAL(12,2) DEFAULT 0, tax_total DECIMAL(12,2) DEFAULT 0, total DECIMAL(12,2),
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id), FOREIGN KEY(wholesale_account_id) REFERENCES wholesale_accounts(id)
);
CREATE TABLE sales_order_items (id INT AUTO_INCREMENT PRIMARY KEY, order_id INT NOT NULL, product_id INT NOT NULL,
 quantity INT, unit_price DECIMAL(12,2), total DECIMAL(12,2),
 FOREIGN KEY(order_id) REFERENCES sales_orders(id) ON DELETE CASCADE, FOREIGN KEY(product_id) REFERENCES products(id));

CREATE TABLE quotations (
 id INT AUTO_INCREMENT PRIMARY KEY, quotation_number VARCHAR(100) UNIQUE, user_id INT, wholesale_account_id INT,
 title VARCHAR(255), status VARCHAR(30) DEFAULT 'draft', delivery_location TEXT, project_details TEXT,
 subtotal DECIMAL(12,2) DEFAULT 0, delivery_charges DECIMAL(12,2) DEFAULT 0, tax DECIMAL(12,2) DEFAULT 0,
 total DECIMAL(12,2) DEFAULT 0, valid_until DATE, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id), FOREIGN KEY(wholesale_account_id) REFERENCES wholesale_accounts(id)
);
CREATE TABLE quotation_items (
 id INT AUTO_INCREMENT PRIMARY KEY, quotation_id INT NOT NULL, product_id INT NOT NULL, quantity INT,
 quoted_price DECIMAL(12,2), line_total DECIMAL(12,2),
 FOREIGN KEY(quotation_id) REFERENCES quotations(id) ON DELETE CASCADE, FOREIGN KEY(product_id) REFERENCES products(id)
);
CREATE TABLE purchase_requests (
 id INT AUTO_INCREMENT PRIMARY KEY, quotation_id INT, user_id INT, status VARCHAR(30),
 document_url VARCHAR(255), created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(quotation_id) REFERENCES quotations(id), FOREIGN KEY(user_id) REFERENCES users(id)
);
CREATE TABLE payments (
 id INT AUTO_INCREMENT PRIMARY KEY, order_id INT, user_id INT, amount DECIMAL(12,2), method VARCHAR(30),
 status VARCHAR(30) DEFAULT 'pending', reference VARCHAR(100), receipt_url VARCHAR(255), created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(order_id) REFERENCES sales_orders(id), FOREIGN KEY(user_id) REFERENCES users(id)
);
CREATE TABLE invoices (id INT AUTO_INCREMENT PRIMARY KEY, order_id INT, invoice_number VARCHAR(100) UNIQUE,
 total DECIMAL(12,2), due_amount DECIMAL(12,2), pdf_url VARCHAR(255), created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(order_id) REFERENCES sales_orders(id));
CREATE TABLE customer_ledgers (id INT AUTO_INCREMENT PRIMARY KEY, user_id INT NOT NULL,
 entry_type VARCHAR(30), amount DECIMAL(12,2), balance DECIMAL(12,2), reference_type VARCHAR(50),
 reference_id INT, note TEXT, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id));
CREATE TABLE coupons (id INT AUTO_INCREMENT PRIMARY KEY, code VARCHAR(50) UNIQUE, discount_type VARCHAR(20),
 discount_value DECIMAL(12,2), minimum_total DECIMAL(12,2) DEFAULT 0, valid_from DATETIME, valid_until DATETIME,
 usage_limit INT, is_active BOOLEAN DEFAULT TRUE);
CREATE TABLE reviews (id INT AUTO_INCREMENT PRIMARY KEY, product_id INT, user_id INT, rating TINYINT CHECK(rating BETWEEN 1 AND 5),
 title VARCHAR(180), body TEXT, status VARCHAR(30) DEFAULT 'pending',
 FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE, FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE);
CREATE TABLE banners (id INT AUTO_INCREMENT PRIMARY KEY, title VARCHAR(255), subtitle TEXT, image_url VARCHAR(255),
 link_url VARCHAR(255), position VARCHAR(50), sort_order INT DEFAULT 0, is_active BOOLEAN DEFAULT TRUE);
CREATE TABLE notifications (id INT AUTO_INCREMENT PRIMARY KEY, user_id INT, title VARCHAR(255), message TEXT,
 is_read BOOLEAN DEFAULT FALSE, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE);
CREATE TABLE audit_logs (id INT AUTO_INCREMENT PRIMARY KEY, user_id INT, action VARCHAR(100), entity_type VARCHAR(50),
 entity_id INT, old_values JSON, new_values JSON, ip_address VARCHAR(45), created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id));
CREATE TABLE website_settings (`key` VARCHAR(100) PRIMARY KEY, `value` TEXT, updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP);
