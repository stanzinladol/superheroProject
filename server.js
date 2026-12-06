// Superhero Management and Mission Tracking System
// Start: npm install && npm start
require('dotenv').config();
const express = require('express');
const mysql = require('mysql2/promise');
const path = require('path');

const app = express();
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'superhero_db',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
 
});

const run = fn => async (req, res) => {
  try { res.json(await fn(req)); }
  catch (err) {
    console.error('API error:', err);
    res.status(400).json({ error: err.sqlMessage || err.message || 'Database request failed' });
  }
};

app.get('/api/health', run(async () => {
  const [rows] = await pool.query('SELECT DATABASE() AS database_name, 1 AS connected');
  return { status: 'ok', ...rows[0] };
}));

app.get('/api/lookups', run(async () => {
  const [[cities], [teams], [villains], [heroes], [missions]] = await Promise.all([
    pool.query('SELECT city_id, city_name FROM city ORDER BY city_name'),
    pool.query('SELECT team_id, team_name FROM team ORDER BY team_name'),
    pool.query('SELECT villain_id, villain_name FROM villain ORDER BY villain_name'),
    pool.query('SELECT hero_id, hero_name FROM superhero ORDER BY hero_name'),
    pool.query('SELECT mission_id, title FROM mission ORDER BY mission_id')
  ]);
  return { cities, teams, villains, heroes, missions };
}));

// Heroes
app.get('/api/heroes', run(async req => {
  const { q = '', status = '' } = req.query;
  const [rows] = await pool.query(
    `SELECT h.hero_id, h.hero_name, h.real_name, h.status, t.team_name, c.city_name
     FROM superhero h JOIN city c ON c.city_id=h.home_city_id
     LEFT JOIN team t ON t.team_id=h.team_id
     WHERE (h.hero_name LIKE ? OR h.real_name LIKE ?) AND (?='' OR h.status=?)
     ORDER BY h.hero_name`, [`%${q}%`, `%${q}%`, status, status]);
  return rows;
}));
app.post('/api/heroes', run(async req => {
  const b = req.body;
  const [r] = await pool.query(
    `INSERT INTO superhero (hero_name,real_name,gender,date_of_birth,team_id,home_city_id,joined_date)
     VALUES (?,?,?,?,?,?,CURDATE())`,
    [b.hero_name,b.real_name,b.gender,b.date_of_birth,b.team_id || null,b.home_city_id]);
  return { hero_id: r.insertId };
}));
app.put('/api/heroes/:id/status', run(async req => {
  await pool.query('UPDATE superhero SET status=? WHERE hero_id=?', [req.body.status, req.params.id]);
  return { ok: true };
}));
app.put('/api/heroes/:id/team', run(async req => {
  await pool.query('UPDATE superhero SET team_id=? WHERE hero_id=?', [req.body.team_id || null, req.params.id]);
  return { ok: true };
}));
app.delete('/api/heroes/:id', run(async req => {
  await pool.query('DELETE FROM superhero WHERE hero_id=?', [req.params.id]);
  return { ok: true };
}));

// Missions
app.get('/api/missions', run(async () => {
  const [rows] = await pool.query(
    `SELECT m.mission_id, m.title, m.objective, c.city_name, v.villain_name,
            m.priority, m.status, m.start_date, m.end_date,
            COUNT(DISTINCT ma.hero_id) AS heroes
     FROM mission m JOIN city c ON c.city_id=m.city_id
     LEFT JOIN villain v ON v.villain_id=m.villain_id
     LEFT JOIN mission_assignment ma ON ma.mission_id=m.mission_id
     GROUP BY m.mission_id,m.title,m.objective,c.city_name,v.villain_name,
              m.priority,m.status,m.start_date,m.end_date
     ORDER BY m.start_date DESC,m.mission_id DESC`);
  return rows;
}));
app.post('/api/missions', run(async req => {
  const b = req.body;
  const [r] = await pool.query(
    `INSERT INTO mission (title,objective,city_id,villain_id,priority,status,start_date)
     VALUES (?,?,?,?,?,'Planned',?)`,
    [b.title,b.objective,b.city_id,b.villain_id || null,b.priority,b.start_date]);
  return { mission_id: r.insertId };
}));
app.post('/api/assign', run(async req => {
  const b = req.body;
  await pool.query('INSERT INTO mission_assignment (mission_id,hero_id,role) VALUES (?,?,?)',
    [b.mission_id,b.hero_id,b.role]);
  return { ok: true };
}));
app.post('/api/missions/:id/complete', run(async req => {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    await conn.query("UPDATE mission_assignment SET outcome='Success',reward_points=? WHERE mission_id=?",
      [Number(req.body.reward || 0),req.params.id]);
    await conn.query("UPDATE mission SET status='Completed',end_date=CURDATE() WHERE mission_id=?", [req.params.id]);
    await conn.query(`UPDATE villain SET status='Defeated' WHERE villain_id=(SELECT villain_id FROM mission WHERE mission_id=?)`, [req.params.id]);
    await conn.commit();
    return { ok: true };
  } catch (err) { await conn.rollback(); throw err; }
  finally { conn.release(); }
}));

// Case files / reports

// Case files / mission history
app.get('/api/history', run(async req => {
  const hero = req.query.hero || '';

  const [rows] = await pool.query(
    `SELECT
        m.mission_id,
        m.title,
        c.city_name,
        m.status AS mission_status,
        h.hero_id,
        h.hero_name,
        ma.role,
        ma.outcome,
        ma.reward_points
     FROM mission m
     JOIN city c
       ON c.city_id = m.city_id
     JOIN mission_assignment ma
       ON ma.mission_id = m.mission_id
     JOIN superhero h
       ON h.hero_id = ma.hero_id
     WHERE h.hero_name LIKE ?
     ORDER BY m.mission_id`,
    [`%${hero}%`]
  );

  return rows;
}));

app.get('/api/reports/leaderboard', run(async () => {
  const [rows] = await pool.query(
    `SELECT h.hero_name,COUNT(ma.mission_id) AS missions,
            COALESCE(SUM(ma.reward_points),0) AS total_rewards,
            COALESCE(SUM(ma.outcome='Success'),0) AS successes
     FROM superhero h LEFT JOIN mission_assignment ma ON ma.hero_id=h.hero_id
     GROUP BY h.hero_id,h.hero_name ORDER BY total_rewards DESC,h.hero_name`);
  return rows;
}));
app.get('/api/reports/injuries', run(async () => {
  const [rows] = await pool.query(
    `SELECT h.hero_name,m.title,i.injury_type,i.severity,i.injury_date,i.recovery_date
     FROM injury i JOIN superhero h ON h.hero_id=i.hero_id
     JOIN mission m ON m.mission_id=i.mission_id ORDER BY i.injury_date DESC`);
  return rows;
}));

// Powers and villains
app.get('/api/hero-powers', run(async () => {
  const [rows] = await pool.query(
    `SELECT hp.hero_id,sp.power_name,sp.category,hp.power_level
     FROM hero_power hp JOIN superpower sp ON sp.power_id=hp.power_id ORDER BY hp.power_level DESC`);
  return rows;
}));
app.get('/api/powers', run(async () => {
  const [rows] = await pool.query('SELECT power_id,power_name FROM superpower ORDER BY power_name');
  return rows;
}));
app.get('/api/villains', run(async () => {
  const [rows] = await pool.query(
    `SELECT v.villain_id,v.villain_name,v.real_name,c.city_name,v.threat_level,v.status,
            v.main_ability,COUNT(DISTINCT m.mission_id) AS missions
     FROM villain v LEFT JOIN city c ON c.city_id=v.base_city_id
     LEFT JOIN mission m ON m.villain_id=v.villain_id
     GROUP BY v.villain_id,v.villain_name,v.real_name,c.city_name,v.threat_level,v.status,v.main_ability
     ORDER BY v.threat_level DESC`);
  return rows;
}));
app.get('/api/cities', run(async () => {
  const [rows] = await pool.query(
    `SELECT c.city_id,c.city_name,c.country,c.population,c.crime_level,
            l.location_name,l.location_type,l.security_level
     FROM city c LEFT JOIN location l ON l.city_id=c.city_id ORDER BY c.city_name,l.location_name`);
  return rows;
}));
app.get('/api/teams', run(async () => {
  const [rows] = await pool.query(
    `SELECT t.team_id,t.team_name,t.formed_date,c.city_name,h.hero_name
     FROM team t JOIN city c ON c.city_id=t.base_city_id
     LEFT JOIN superhero h ON h.team_id=t.team_id ORDER BY t.team_name,h.hero_name`);
  return rows;
}));
app.post('/api/teams', run(async req => {
  const [r] = await pool.query('INSERT INTO team (team_name,formed_date,base_city_id) VALUES (?,CURDATE(),?)',
    [req.body.team_name,req.body.base_city_id]);
  return { team_id: r.insertId };
}));
app.post('/api/hero-powers', run(async req => {
  const b = req.body;
  await pool.query(`INSERT INTO hero_power (hero_id,power_id,power_level) VALUES (?,?,?)
    ON DUPLICATE KEY UPDATE power_level=VALUES(power_level)`, [b.hero_id,b.power_id,b.power_level]);
  return { ok: true };
}));
app.post('/api/injuries', run(async req => {
  const b = req.body;
  await pool.query(`INSERT INTO injury (mission_id,hero_id,injury_type,severity,injury_date)
    VALUES (?,?,?,?,CURDATE())`, [b.mission_id,b.hero_id,b.injury_type,b.severity]);
  return { ok: true };
}));

app.get('*', (req,res) => {
  if (req.path.startsWith('/api/')) return res.status(404).json({ error: 'API route not found' });
  res.sendFile(path.join(__dirname,'public','index.html'));
});

const PORT = Number(process.env.PORT || 3000);
(async () => {
  try {
    const conn = await pool.getConnection();
    await conn.query('SELECT 1');
    conn.release();
    console.log(`MySQL connected to database: ${process.env.DB_NAME || 'superhero_db'}`);
    app.listen(PORT, () => console.log(`Website running at http://localhost:${PORT}`));
  } catch (err) {
    console.error('\nCould not connect to MySQL. Check your .env settings and make sure MySQL is running.');
    console.error(err.message);
    process.exit(1);
  }
})();
