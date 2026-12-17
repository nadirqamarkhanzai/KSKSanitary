USE ksk_sanitary;

INSERT INTO roles (name, description) VALUES
('Super Admin','Full system access'),('Admin','Administration access'),('Sales Manager','Sales and quotations'),
('Sales Executive','Orders and quotations'),('Inventory Manager','Inventory and warehouses'),
('Warehouse Staff','Stock movements'),('Accounts Manager','Payments and ledgers'),
('Purchase Manager','Suppliers and purchasing'),('Retail Customer','Retail account'),('Wholesale Dealer','Approved dealer'),
('Distributor','Approved distributor');

INSERT INTO permissions (name) VALUES ('products.manage'),('orders.manage'),('inventory.manage'),('payments.manage'),
('quotations.manage'),('dealers.manage'),('reports.view'),('settings.manage');

INSERT INTO warehouses (name,address,city,is_primary) VALUES ('Main Karachi Warehouse','Main Industrial Area','Karachi',TRUE);

INSERT INTO categories (name,slug,image_url,sort_order) VALUES
('Bathroom','bathroom','',1),('Kitchen','kitchen','',2),('Sanitary Ware','sanitary-ware','',3),
('Plumbing','plumbing','',4),('Tiles & Construction','tiles-construction','',5);

INSERT INTO categories (parent_id,name,slug,sort_order) VALUES
(1,'Bathroom Taps','bathroom-taps',1),(1,'Shower Sets','shower-sets',2),(1,'Wash Basins','wash-basins',3),
(1,'Toilets','toilets',4),(1,'Bathroom Accessories','bathroom-accessories',5),
(2,'Kitchen Sinks','kitchen-sinks',1),(2,'Kitchen Faucets','kitchen-faucets',2),
(3,'One-Piece Toilets','one-piece-toilets',1),(3,'Wall Hung Toilets','wall-hung-toilets',2),
(4,'PVC Pipes','pvc-pipes',1),(4,'PPRC Pipes','pprc-pipes',2),(4,'Water Pumps','water-pumps',3),
(5,'Floor Tiles','floor-tiles',1),(5,'Wall Tiles','wall-tiles',2);

INSERT INTO brands (name,slug,logo_url) VALUES
('KSK Premium','ksk-premium',''),('Grohe','grohe',''),('Master Sanitary','master-sanitary',''),
('Faisal','faisal',''),('Roco','roco',''),('Porta','porta','');

INSERT INTO price_groups (name,discount_percent) VALUES ('Retail',0),('Dealer',12),('Distributor',18),('Project',22);

INSERT INTO products (category_id,brand_id,name,slug,sku,short_description,description,retail_price,cost_price,sale_price,material,color,is_featured) VALUES
(6,1,'KSK Wall Mounted Basin Mixer','ksk-wall-mounted-basin-mixer','KSK-BM-101','Modern chrome basin mixer','Premium single-lever basin mixer with corrosion-resistant finish.',12850,7900,11250,'Brass','Chrome',TRUE),
(7,2,'Grohe Rain Shower Set','grohe-rain-shower-set','GRH-SH-220','Luxury rain shower system','Contemporary rain shower set with smooth water control.',24500,16500,21900,'Stainless Steel','Chrome',TRUE),
(3,3,'Master Ceramic Counter Basin','master-counter-basin','MST-CB-310','Elegant ceramic counter basin','High-quality counter basin with a polished glazed finish.',18500,12000,NULL,'Ceramic','White',TRUE),
(8,4,'Faisal One-Piece Toilet','faisal-one-piece-toilet','FSL-OP-410','Water-saving one-piece toilet','Modern one-piece toilet with dual flush system.',42000,29000,38900,'Ceramic','White',TRUE),
(9,5,'Roco Wall Hung Toilet','roco-wall-hung-toilet','ROC-WH-510','Space-saving wall hung toilet','Premium wall-hung design with concealed cistern compatibility.',36500,24500,NULL,'Ceramic','White',FALSE),
(11,1,'KSK PPRC Pipe 25mm','ksk-pprc-pipe-25','KSK-PPR-251','Durable PPRC plumbing pipe','Heat and pressure resistant PPRC pipe for cold and hot water.',1850,1250,NULL,'PPRC','Green',FALSE),
(12,6,'Porta Pedestal Basin','porta-pedestal-basin','PTR-PD-610','Classic pedestal basin','Durable and elegant ceramic pedestal basin.',15500,10500,13900,'Ceramic','White',TRUE),
(13,3,'Master Matte Floor Tile','master-matte-floor-tile','MST-FL-711','Modern matte floor tile','Large-format matte tile for bathrooms and living areas.',3200,2100,NULL,'Ceramic','Beige',TRUE);

INSERT INTO product_images (product_id,image_url,alt_text,is_primary,sort_order)
SELECT id, CONCAT('/images/products/product-',id,'.svg'), name, TRUE, 1 FROM products;

INSERT INTO inventory (product_id,warehouse_id,quantity,reserved_quantity,low_stock_level)
SELECT id,1,CASE id WHEN 1 THEN 24 WHEN 2 THEN 12 WHEN 3 THEN 18 WHEN 4 THEN 8 WHEN 5 THEN 6 WHEN 6 THEN 120 WHEN 7 THEN 20 WHEN 8 THEN 75 ELSE 20 END,0,5
FROM products;

INSERT INTO website_settings (`key`,`value`) VALUES
('store_name','KSK Sanitary'),('currency','PKR'),('whatsapp','923112425497'),
('announcement','Free delivery in Karachi on orders above Rs. 25,000'),('shipping_charges','350');
