# Installation

## Requirements
- Node.js 18+
- MySQL 8+

## Setup
1. Copy `backend/.env.example` to `backend/.env` and configure database credentials.
2. Create the database and load sample data:
   ```bash
   mysql -u root -p < database/schema.sql
   mysql -u root -p < database/seed.sql
   ```
3. Install and start the API:
   ```bash
   cd backend
   npm install
   npm start
   ```
4. Serve `frontend/` with VS Code Live Server or any static web server.
5. Open `frontend/index.html`.

The API listens on `http://localhost:5000/api`.
