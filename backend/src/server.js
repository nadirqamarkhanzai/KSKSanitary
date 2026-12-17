require("dotenv").config();
const app = require("./app");
const pool = require("./config/db");
const port = process.env.PORT || 5000;

async function start() {
  try {
    await pool.query("SELECT 1");
    app.listen(port, () => console.log(`KSK Sanitary API listening on port ${port}`));
  } catch (error) {
    console.error("Database connection failed:", error.message);
    process.exit(1);
  }
}

if (require.main === module) start();
module.exports = app;
