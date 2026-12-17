const express = require("express");
const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const { z } = require("zod");
const db = require("../config/db");
const { authenticate, authorize } = require("../middleware/auth");

const router = express.Router();

function signToken(user) {
  return jwt.sign({ id: user.id, role: user.role }, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN || "7d",
  });
}

function validate(schema) {
  return (req, res, next) => {
    const result = schema.safeParse(req.body);
    if (!result.success) {
      return res.status(400).json({ success: false, message: "Validation failed", errors: result.error.flatten() });
    }
    req.validated = result.data;
    return next();
  };
}

router.get("/health", (req, res) => res.json({ success: true, status: "healthy" }));

router.post("/auth/register", validate(z.object({
  first_name: z.string().min(2),
  last_name: z.string().min(2),
  email: z.string().email(),
  mobile: z.string().min(10),
  password: z.string().min(8),
  city: z.string().optional(),
  address: z.string().optional(),
})), async (req, res, next) => {
  try {
    const data = req.validated;
    const [existing] = await db.query("SELECT id FROM users WHERE email = ?", [data.email]);
    if (existing.length) return res.status(409).json({ success: false, message: "Email already registered" });
    const password_hash = await bcrypt.hash(data.password, 12);
    const [result] = await db.query(
      "INSERT INTO users (role, first_name, last_name, email, mobile, password_hash) VALUES ('retail', ?, ?, ?, ?, ?)",
      [data.first_name, data.last_name, data.email, data.mobile, password_hash]
    );
    if (data.city || data.address) {
      await db.query("INSERT INTO customer_addresses (user_id, label, address, city) VALUES (?, 'Default', ?, ?)",
        [result.insertId, data.address || "", data.city || ""]);
    }
    const user = { id: result.insertId, role: "retail" };
    res.status(201).json({ success: true, token: signToken(user), user });
  } catch (error) { next(error); }
});

router.post("/auth/login", validate(z.object({
  login: z.string().min(3),
  password: z.string().min(1),
})), async (req, res, next) => {
  try {
    const { login, password } = req.validated;
    const [rows] = await db.query(
      "SELECT id, role, first_name, last_name, email, password_hash, status FROM users WHERE email = ? OR mobile = ? LIMIT 1",
      [login, login]
    );
    if (!rows.length) return res.status(401).json({ success: false, message: "Invalid credentials" });
    const user = rows[0];
    if (user.status !== "active") return res.status(403).json({ success: false, message: "Account is not active" });
    if (!(await bcrypt.compare(password, user.password_hash))) {
      return res.status(401).json({ success: false, message: "Invalid credentials" });
    }
    res.json({
      success: true,
      token: signToken(user),
      user: { id: user.id, role: user.role, first_name: user.first_name, last_name: user.last_name, email: user.email },
    });
  } catch (error) { next(error); }
});

router.get("/catalog/categories", async (req, res, next) => {
  try {
    const [rows] = await db.query("SELECT id, name, slug, image_url, parent_id FROM categories WHERE is_active = 1 ORDER BY sort_order");
    res.json({ success: true, data: rows });
  } catch (error) { next(error); }
});

router.get("/catalog/brands", async (req, res, next) => {
  try {
    const [rows] = await db.query("SELECT id, name, slug, logo_url FROM brands WHERE is_active = 1 ORDER BY name");
    res.json({ success: true, data: rows });
  } catch (error) { next(error); }
});

router.get("/catalog/products", async (req, res, next) => {
  try {
    const { category, brand, search, featured, limit = 24 } = req.query;
    let sql = `SELECT p.*, c.name AS category_name, b.name AS brand_name,
      (SELECT pi.image_url FROM product_images pi WHERE pi.product_id=p.id AND pi.is_primary=1 LIMIT 1) AS image_url
      FROM products p LEFT JOIN categories c ON c.id=p.category_id LEFT JOIN brands b ON b.id=p.brand_id WHERE p.is_active=1`;
    const params = [];
    if (category) { sql += " AND (c.slug=? OR c.id=?)"; params.push(category, category); }
    if (brand) { sql += " AND (b.slug=? OR b.id=?)"; params.push(brand, brand); }
    if (search) { sql += " AND (p.name LIKE ? OR p.sku LIKE ?)"; params.push(`%${search}%`, `%${search}%`); }
    if (featured === "true") sql += " AND p.is_featured=1";
    sql += " ORDER BY p.is_featured DESC, p.created_at DESC LIMIT ?";
    params.push(Math.min(Number(limit) || 24, 100));
    const [rows] = await db.query(sql, params);
    res.json({ success: true, data: rows });
  } catch (error) { next(error); }
});

router.get("/catalog/products/:id", async (req, res, next) => {
  try {
    const [products] = await db.query(
      `SELECT p.*, c.name AS category_name, b.name AS brand_name
       FROM products p LEFT JOIN categories c ON c.id=p.category_id LEFT JOIN brands b ON b.id=p.brand_id
       WHERE p.id=? AND p.is_active=1`, [req.params.id]
    );
    if (!products.length) return res.status(404).json({ success: false, message: "Product not found" });
    const [images] = await db.query("SELECT id,image_url,alt_text,is_primary FROM product_images WHERE product_id=? ORDER BY sort_order", [req.params.id]);
    res.json({ success: true, data: { ...products[0], images } });
  } catch (error) { next(error); }
});

router.post("/cart/checkout", authenticate, validate(z.object({
  items: z.array(z.object({ product_id: z.number().int().positive(), quantity: z.number().int().positive() })).min(1),
  shipping_address: z.string().min(5),
  payment_method: z.enum(["cod", "bank_transfer", "online"]),
})), async (req, res, next) => {
  const connection = await db.getConnection();
  try {
    await connection.beginTransaction();
    let subtotal = 0;
    const orderItems = [];
    for (const item of req.validated.items) {
      const [rows] = await connection.query(
        "SELECT p.id,p.retail_price,i.quantity FROM products p JOIN inventory i ON i.product_id=p.id JOIN warehouses w ON w.id=i.warehouse_id WHERE p.id=? AND w.is_primary=1 FOR UPDATE",
        [item.product_id]
      );
      if (!rows.length || rows[0].quantity < item.quantity) throw Object.assign(new Error("Product unavailable or insufficient stock"), { status: 409 });
      subtotal += Number(rows[0].retail_price) * item.quantity;
      orderItems.push({ ...item, price: Number(rows[0].retail_price) });
      await connection.query("UPDATE inventory SET quantity=quantity-? WHERE product_id=? AND warehouse_id=(SELECT id FROM warehouses WHERE is_primary=1 LIMIT 1)", [item.quantity, item.product_id]);
    }
    const [order] = await connection.query(
      "INSERT INTO sales_orders (order_number,user_id,order_type,status,payment_status,payment_method,shipping_address,subtotal,total) VALUES (UUID(), ?, 'retail', 'pending', 'pending', ?, ?, ?, ?)",
      [req.user.id, req.validated.payment_method, req.validated.shipping_address, subtotal, subtotal]
    );
    for (const item of orderItems) {
      await connection.query("INSERT INTO sales_order_items (order_id,product_id,quantity,unit_price,total) VALUES (?,?,?,?,?)",
        [order.insertId, item.product_id, item.quantity, item.price, item.quantity * item.price]);
    }
    await connection.commit();
    res.status(201).json({ success: true, order_id: order.insertId, total: subtotal });
  } catch (error) {
    await connection.rollback();
    next(error);
  } finally { connection.release(); }
});

router.post("/wholesale/register", validate(z.object({
  business_name: z.string().min(2),
  owner_name: z.string().min(2),
  contact_person: z.string().min(2),
  email: z.string().email(),
  mobile: z.string().min(10),
  whatsapp: z.string().optional(),
  business_type: z.string().min(2),
  ntn: z.string().optional(),
  address: z.string().min(5),
  city: z.string().min(2),
  password: z.string().min(8),
})), async (req, res, next) => {
  try {
    const data = req.validated;
    const [existing] = await db.query("SELECT id FROM users WHERE email=?", [data.email]);
    if (existing.length) return res.status(409).json({ success: false, message: "Email already registered" });
    const password_hash = await bcrypt.hash(data.password, 12);
    const [user] = await db.query(
      "INSERT INTO users (role,first_name,last_name,email,mobile,password_hash,status) VALUES ('wholesale',?, '', ?, ?, ?, 'pending')",
      [data.owner_name, data.email, data.mobile, password_hash]
    );
    await db.query(
      "INSERT INTO wholesale_accounts (user_id,business_name,owner_name,contact_person,whatsapp,ntn,business_type,address,city,status) VALUES (?,?,?,?,?,?,?,?,?, 'pending')",
      [user.insertId, data.business_name, data.owner_name, data.contact_person, data.whatsapp || data.mobile, data.ntn || null, data.business_type, data.address, data.city]
    );
    res.status(201).json({ success: true, message: "Application submitted for verification" });
  } catch (error) { next(error); }
});

router.get("/wholesale/account", authenticate, authorize("wholesale", "distributor", "admin", "super_admin"), async (req, res, next) => {
  try {
    const [rows] = await db.query("SELECT * FROM wholesale_accounts WHERE user_id=?", [req.user.id]);
    if (!rows.length) return res.status(404).json({ success: false, message: "Wholesale account not found" });
    res.json({ success: true, data: rows[0] });
  } catch (error) { next(error); }
});

router.post("/rfq", authenticate, authorize("wholesale", "distributor"), validate(z.object({
  title: z.string().min(3),
  delivery_location: z.string().min(5),
  project_details: z.string().optional(),
  items: z.array(z.object({ product_id: z.number().positive(), quantity: z.number().int().positive() })).min(1),
})), async (req, res, next) => {
  const connection = await db.getConnection();
  try {
    await connection.beginTransaction();
    const [account] = await connection.query("SELECT id,status FROM wholesale_accounts WHERE user_id=?", [req.user.id]);
    if (!account.length || account[0].status !== "approved") throw Object.assign(new Error("Wholesale account is not approved"), { status: 403 });
    const [rfq] = await connection.query(
      "INSERT INTO quotations (quotation_number,user_id,wholesale_account_id,title,status,delivery_location,project_details) VALUES (UUID(),?,?,?,?,?,?)",
      [req.user.id, account[0].id, req.validated.title, "submitted", req.validated.delivery_location, req.validated.project_details || null]
    );
    for (const item of req.validated.items) {
      await connection.query("INSERT INTO quotation_items (quotation_id,product_id,quantity) VALUES (?,?,?)",
        [rfq.insertId, item.product_id, item.quantity]);
    }
    await connection.commit();
    res.status(201).json({ success: true, quotation_id: rfq.insertId });
  } catch (error) { await connection.rollback(); next(error); }
  finally { connection.release(); }
});

router.get("/admin/dashboard", authenticate, authorize("admin", "super_admin"), async (req, res, next) => {
  try {
    const queries = [
      ["SELECT COUNT(*) AS value FROM sales_orders", "total_orders"],
      ["SELECT COALESCE(SUM(total),0) AS value FROM sales_orders WHERE payment_status='paid'", "total_revenue"],
      ["SELECT COUNT(*) AS value FROM users WHERE role='retail'", "customers"],
      ["SELECT COUNT(*) AS value FROM wholesale_accounts WHERE status='pending'", "pending_dealers"],
      ["SELECT COUNT(*) AS value FROM products WHERE is_active=1", "products"],
      ["SELECT COUNT(*) AS value FROM inventory WHERE quantity<=low_stock_level", "low_stock"],
    ];
    const stats = {};
    for (const [sql, key] of queries) {
      const [rows] = await db.query(sql);
      stats[key] = Number(rows[0].value);
    }
    res.json({ success: true, data: stats });
  } catch (error) { next(error); }
});

router.put("/admin/wholesale/:id/status", authenticate, authorize("admin", "super_admin"), validate(z.object({
  status: z.enum(["approved", "rejected", "suspended"]),
})), async (req, res, next) => {
  try {
    await db.query("UPDATE wholesale_accounts SET status=? WHERE id=?", [req.validated.status, req.params.id]);
    await db.query("UPDATE users u JOIN wholesale_accounts w ON w.user_id=u.id SET u.status=? WHERE w.id=?",
      [req.validated.status === "approved" ? "active" : req.validated.status, req.params.id]);
    res.json({ success: true, message: "Wholesale status updated" });
  } catch (error) { next(error); }
});

module.exports = router;
