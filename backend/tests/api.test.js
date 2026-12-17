const test = require("node:test");
const assert = require("node:assert");

test("project API source includes health route", () => {
  const fs = require("node:fs");
  const source = fs.readFileSync(require("node:path").join(__dirname, "..", "src", "routes", "index.js"), "utf8");
  assert.match(source, /\/health/);
});

test("schema includes core financial and stock tables", () => {
  const fs = require("node:fs");
  const source = fs.readFileSync(require("node:path").join(__dirname, "..", "..", "database", "schema.sql"), "utf8");
  for (const table of ["products", "inventory", "sales_orders", "payments", "audit_logs", "quotations"]) {
    assert.match(source, new RegExp(`CREATE TABLE ${table}`));
  }
});
