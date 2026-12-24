PRAGMA foreign_keys=ON;
CREATE TABLE alembic_version (
	version_num VARCHAR(32) NOT NULL, 
	CONSTRAINT alembic_version_pkc PRIMARY KEY (version_num)
);
CREATE TABLE application_settings (
	name TEXT NOT NULL, 
	value TEXT NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	UNIQUE (name)
);
CREATE TABLE audit_logs (
	user_id INTEGER, 
	action TEXT NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(user_id) REFERENCES users (id)
);
CREATE TABLE automation_rules (
	type TEXT NOT NULL, 
	template_id INTEGER NOT NULL, 
	recipient TEXT NOT NULL, 
	conditions JSON NOT NULL, 
	enabled BOOLEAN NOT NULL, 
	manual BOOLEAN NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(template_id) REFERENCES templates (id), 
	UNIQUE (type)
);
CREATE TABLE customers (
	phone TEXT NOT NULL, 
	name TEXT NOT NULL, 
	email TEXT NOT NULL, 
	consent BOOLEAN NOT NULL, 
	consent_time DATETIME, 
	status TEXT NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	UNIQUE (phone)
);
CREATE TABLE etl_errors (
	job_id INTEGER NOT NULL, 
	raw_id INTEGER NOT NULL, 
	reason TEXT NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(job_id) REFERENCES etl_jobs (id), 
	FOREIGN KEY(raw_id) REFERENCES raw_records (id)
);
CREATE TABLE etl_jobs (
	import_id INTEGER NOT NULL, 
	processed INTEGER NOT NULL, 
	skipped INTEGER NOT NULL, 
	failed INTEGER NOT NULL, 
	status TEXT NOT NULL, 
	detail TEXT NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(import_id) REFERENCES raw_imports (id)
);
CREATE TABLE events (
	"key" TEXT NOT NULL, 
	type TEXT NOT NULL, 
	reference TEXT NOT NULL, 
	previous TEXT, 
	value TEXT NOT NULL, 
	payload JSON NOT NULL, 
	status TEXT NOT NULL, 
	raw_id INTEGER NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(raw_id) REFERENCES raw_records (id), 
	UNIQUE ("key")
);
CREATE TABLE inventory_transactions (
	product_id INTEGER NOT NULL, 
	"before" INTEGER, 
	"after" INTEGER NOT NULL, 
	raw_id INTEGER NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(product_id) REFERENCES products (id), 
	FOREIGN KEY(raw_id) REFERENCES raw_records (id)
);
CREATE TABLE message_approvals (
	event_id INTEGER NOT NULL, 
	rule_id INTEGER NOT NULL, 
	customer_id INTEGER NOT NULL, 
	template_id INTEGER NOT NULL, 
	snapshot JSON NOT NULL, 
	status TEXT NOT NULL, 
	user_id INTEGER, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(customer_id) REFERENCES customers (id), 
	FOREIGN KEY(event_id) REFERENCES events (id), 
	FOREIGN KEY(rule_id) REFERENCES automation_rules (id), 
	FOREIGN KEY(template_id) REFERENCES templates (id), 
	FOREIGN KEY(user_id) REFERENCES users (id), 
	UNIQUE (event_id, customer_id)
);
CREATE TABLE message_logs (
	approval_id INTEGER NOT NULL, 
	message_id TEXT, 
	status TEXT NOT NULL, 
	attempts INTEGER NOT NULL, 
	sent DATETIME, 
	response JSON NOT NULL, 
	error TEXT NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(approval_id) REFERENCES message_approvals (id), 
	UNIQUE (message_id)
);
CREATE TABLE order_items (
	order_id INTEGER NOT NULL, 
	product_id INTEGER NOT NULL, 
	quantity INTEGER NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(order_id) REFERENCES orders (id), 
	FOREIGN KEY(product_id) REFERENCES products (id), 
	UNIQUE (order_id, product_id)
);
CREATE TABLE orders (
	number TEXT NOT NULL, 
	customer_id INTEGER NOT NULL, 
	amount NUMERIC(14, 2) NOT NULL, 
	status TEXT NOT NULL, 
	order_date DATE NOT NULL, 
	version INTEGER NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(customer_id) REFERENCES customers (id), 
	UNIQUE (number)
);
CREATE TABLE products (
	code TEXT NOT NULL, 
	name TEXT NOT NULL, 
	category TEXT NOT NULL, 
	quantity INTEGER NOT NULL, 
	price NUMERIC(14, 2) NOT NULL, 
	supplier TEXT NOT NULL, 
	version INTEGER NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id)
);
CREATE INDEX ix_products_code ON products(code);
CREATE TABLE raw_imports (
	filename TEXT NOT NULL, 
	kind TEXT NOT NULL, 
	original BLOB NOT NULL, 
	headers JSON NOT NULL, 
	state TEXT NOT NULL, 
	mapping JSON NOT NULL, 
	user_id INTEGER NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(user_id) REFERENCES users (id)
);
CREATE TABLE raw_records (
	import_id INTEGER NOT NULL, 
	line INTEGER NOT NULL, 
	data JSON NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(import_id) REFERENCES raw_imports (id), 
	UNIQUE (import_id, line)
);
CREATE TABLE template_variables (
	template_id INTEGER NOT NULL, 
	position INTEGER NOT NULL, 
	source TEXT NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	FOREIGN KEY(template_id) REFERENCES templates (id), 
	UNIQUE (template_id, position)
);
CREATE TABLE templates (
	name TEXT NOT NULL, 
	language TEXT NOT NULL, 
	type TEXT NOT NULL, 
	body TEXT NOT NULL, 
	active BOOLEAN NOT NULL, 
	approved BOOLEAN NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, content_sid VARCHAR(34), 
	PRIMARY KEY (id), 
	UNIQUE (name, language, type)
);
CREATE TABLE users (
	username TEXT NOT NULL, 
	password_hash TEXT NOT NULL, 
	role TEXT NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	UNIQUE (username)
);
CREATE TABLE webhook_events (
	"key" TEXT NOT NULL, 
	message_id TEXT NOT NULL, 
	status TEXT NOT NULL, 
	payload JSON NOT NULL, 
	id INTEGER NOT NULL, 
	created DATETIME NOT NULL, 
	updated DATETIME NOT NULL, 
	PRIMARY KEY (id), 
	UNIQUE ("key")
);
CREATE INDEX ix_application_settings_created ON application_settings (created);
CREATE INDEX ix_audit_logs_created ON audit_logs (created);
CREATE INDEX ix_audit_logs_user_id ON audit_logs (user_id);
CREATE INDEX ix_automation_rules_created ON automation_rules (created);
CREATE INDEX ix_automation_rules_template_id ON automation_rules (template_id);
CREATE INDEX ix_customers_created ON customers (created);
CREATE INDEX ix_etl_errors_created ON etl_errors (created);
CREATE INDEX ix_etl_errors_job_id ON etl_errors (job_id);
CREATE INDEX ix_etl_errors_raw_id ON etl_errors (raw_id);
CREATE INDEX ix_etl_jobs_created ON etl_jobs (created);
CREATE INDEX ix_etl_jobs_import_id ON etl_jobs (import_id);
CREATE INDEX ix_events_created ON events (created);
CREATE INDEX ix_events_raw_id ON events (raw_id);
CREATE INDEX ix_events_type ON events (type);
CREATE INDEX ix_inventory_transactions_created ON inventory_transactions (created);
CREATE INDEX ix_inventory_transactions_product_id ON inventory_transactions (product_id);
CREATE UNIQUE INDEX ix_inventory_transactions_raw_id ON inventory_transactions (raw_id);
CREATE INDEX ix_message_approvals_created ON message_approvals (created);
CREATE INDEX ix_message_approvals_customer_id ON message_approvals (customer_id);
CREATE INDEX ix_message_approvals_event_id ON message_approvals (event_id);
CREATE INDEX ix_message_approvals_rule_id ON message_approvals (rule_id);
CREATE INDEX ix_message_approvals_status ON message_approvals (status);
CREATE INDEX ix_message_approvals_template_id ON message_approvals (template_id);
CREATE INDEX ix_message_approvals_user_id ON message_approvals (user_id);
CREATE UNIQUE INDEX ix_message_logs_approval_id ON message_logs (approval_id);
CREATE INDEX ix_message_logs_created ON message_logs (created);
CREATE INDEX ix_message_logs_status ON message_logs (status);
CREATE INDEX ix_order_items_created ON order_items (created);
CREATE INDEX ix_order_items_order_id ON order_items (order_id);
CREATE INDEX ix_order_items_product_id ON order_items (product_id);
CREATE INDEX ix_orders_created ON orders (created);
CREATE INDEX ix_orders_customer_id ON orders (customer_id);
CREATE INDEX ix_orders_status ON orders (status);
CREATE INDEX ix_products_created ON products (created);
CREATE INDEX ix_raw_imports_created ON raw_imports (created);
CREATE INDEX ix_raw_imports_user_id ON raw_imports (user_id);
CREATE INDEX ix_raw_records_created ON raw_records (created);
CREATE INDEX ix_raw_records_import_id ON raw_records (import_id);
CREATE INDEX ix_template_variables_created ON template_variables (created);
CREATE INDEX ix_template_variables_template_id ON template_variables (template_id);
CREATE INDEX ix_templates_created ON templates (created);
CREATE INDEX ix_users_created ON users (created);
CREATE INDEX ix_webhook_events_created ON webhook_events (created);
CREATE INDEX ix_webhook_events_message_id ON webhook_events (message_id);
