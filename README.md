# Superhero Management and Mission Tracking System

This package keeps the original pixel-art website interface and connects it to MySQL.

## Folder structure

```text
superhero-mission-tracker/
├── public/
│   └── index.html
├── server.js
├── package.json
├── .env.example
├── superhero_db.sql
└── README.md
```

## Step 1 — Install / start MySQL on macOS

1. Install MySQL Community Server (and optionally MySQL Workbench) if it is not installed.
2. Start the MySQL server. If installed with Homebrew, run `brew services start mysql`. If installed with the Oracle installer, start it from System Settings / the MySQL preference pane.
3. Check the command exists with `mysql --version`.
4. Open MySQL Workbench and connect to your local MySQL server, or use Terminal: `mysql -u root -p`.

## Step 2 — Create the database

In MySQL Workbench:

1. Open `superhero_db.sql` from this project folder.
2. Read the script before running it. It begins with `DROP DATABASE IF EXISTS superhero_db;`, so running it replaces the existing `superhero_db` database and its data.
3. Click the lightning-bolt Execute button to run the whole script.
4. Refresh the SCHEMAS panel. You should see `superhero_db` with tables such as `mission`, `mission_assignment`, `injury`, `superhero`, and the view `v_mission_history`.

Alternative Terminal import (the SQL script is destructive to an existing database of the same name):

```bash
mysql -u root -p < superhero_db.sql
```

Verify in MySQL Workbench or the MySQL prompt:

```sql
USE superhero_db;
SELECT COUNT(*) AS mission_count FROM mission;
SELECT COUNT(*) AS injury_count FROM injury;
SELECT * FROM v_mission_history LIMIT 5;
```

## Step 3 — Open the project in VS Code

1. Extract this ZIP file.
2. In VS Code choose **File → Open Folder** and select `superhero-mission-tracker`.
3. Open Terminal → New Terminal. Make sure the terminal is in the folder containing `package.json` and `server.js`.
4. Run `pwd` and `ls` to check the folder. You should see `package.json`, `server.js`, `public`, and `superhero_db.sql`.

## Step 4 — Configure the MySQL password

In the VS Code terminal:

```bash
cp .env.example .env
```

Open `.env` in VS Code and set `DB_PASSWORD` to the password for your MySQL `root` account. Example:

```env
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=your_actual_mysql_password
DB_NAME=superhero_db
PORT=3000
```

Do not include quotation marks around the password. If your MySQL root account has no password, leave `DB_PASSWORD=` blank. Keep `.env` private; it is excluded by `.gitignore` and should not be uploaded to GitHub.

## Step 5 — Install Node packages

```bash
npm install
```

This installs Express, mysql2, and dotenv using `package.json`. Do not run `npm start` from a parent folder that does not contain `package.json`.

## Step 6 — Start the website

```bash
npm start
```

A successful start prints messages similar to:

```text
MySQL connected to database: superhero_db
Website running at http://localhost:3000
```

Keep this terminal open. Open the website at:

`http://localhost:3000`

## Step 7 — Test the database/API

Open these URLs in your browser while the server is running:

- `http://localhost:3000/api/health` — should return `"status":"ok"` and `"database_name":"superhero_db"`.
- `http://localhost:3000/api/missions` — should return mission records.
- `http://localhost:3000/api/history` — should return mission assignment history.
- `http://localhost:3000/api/reports/leaderboard` — should return hero reward totals.
- `http://localhost:3000/api/reports/injuries` — should return injury records.

If the API URLs return a JSON error, read the error in the browser and the VS Code terminal. If `/api/health` fails, fix the MySQL service, password, database name, or SQL import before troubleshooting the page design.

## Troubleshooting

- **Access denied for user `root`:** the password in `.env` is wrong, or the MySQL account uses a different username. Update `.env`.
- **ECONNREFUSED 127.0.0.1:3306:** MySQL Server is not running or uses another port.
- **Unknown database `superhero_db`:** import `superhero_db.sql` first.
- **Cannot GET `/`:** check that the file is named `public/index.html` and that you started the server from this project.
- **Port 3000 already in use:** stop the older server with Ctrl+C, or change `PORT=3001` in `.env` and visit `http://localhost:3001`.
- **Mission/report sections show errors:** open the matching `/api/...` URL above and inspect the error; the server terminal also prints database errors.

## Important

The SQL file intentionally contains sample data and begins by dropping and recreating `superhero_db`. Back up any real data before executing it again. The `.env` file contains your database password; never share it or commit it to GitHub.
