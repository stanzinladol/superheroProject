-- =====================================================================
--  SUPERHERO MANAGEMENT AND MISSION TRACKING SYSTEM  (MySQL 8.0.16+)
--  Run the whole file in MySQL Workbench or:  mysql -u root -p < superhero_db.sql
-- =====================================================================

DROP DATABASE IF EXISTS superhero_db;
CREATE DATABASE superhero_db;
USE superhero_db;

-- =====================================================================
-- PART 1: TABLES (10 tables)
-- =====================================================================

-- 1. CITY : cities the heroes protect
CREATE TABLE city (
    city_id     INT AUTO_INCREMENT PRIMARY KEY,
    city_name   VARCHAR(60)  NOT NULL UNIQUE,
    country     VARCHAR(60)  NOT NULL,
    population  INT          NOT NULL CHECK (population > 0),
    crime_level ENUM('Low','Medium','High','Critical') NOT NULL DEFAULT 'Medium'
);

-- 2. LOCATION : protected locations inside a city (1 city -> many locations)
CREATE TABLE location (
    location_id    INT AUTO_INCREMENT PRIMARY KEY,
    city_id        INT          NOT NULL,
    location_name  VARCHAR(100) NOT NULL,
    location_type  ENUM('Hospital','Bank','Museum','Power Plant','Airport',
                        'School','Government','Harbor') NOT NULL,
    security_level TINYINT      NOT NULL CHECK (security_level BETWEEN 1 AND 5),
    UNIQUE (city_id, location_name),
    FOREIGN KEY (city_id) REFERENCES city(city_id) ON DELETE CASCADE
);

-- 3. TEAM : superhero team formation
CREATE TABLE team (
    team_id      INT AUTO_INCREMENT PRIMARY KEY,
    team_name    VARCHAR(60) NOT NULL UNIQUE,
    formed_date  DATE        NOT NULL,
    base_city_id INT         NOT NULL,
    FOREIGN KEY (base_city_id) REFERENCES city(city_id)
);

-- 4. SUPERHERO : identities (1 team -> many heroes; a hero may be teamless)
CREATE TABLE superhero (
    hero_id      INT AUTO_INCREMENT PRIMARY KEY,
    hero_name    VARCHAR(60)  NOT NULL UNIQUE,
    real_name    VARCHAR(100) NOT NULL,
    gender       ENUM('M','F','Other') NOT NULL,
    date_of_birth DATE        NOT NULL,
    team_id      INT          NULL,
    home_city_id INT          NOT NULL,
    status       ENUM('Active','Injured','Retired','Missing') NOT NULL DEFAULT 'Active',
    joined_date  DATE         NOT NULL,
    FOREIGN KEY (team_id)      REFERENCES team(team_id) ON DELETE SET NULL,
    FOREIGN KEY (home_city_id) REFERENCES city(city_id)
);

-- 5. SUPERPOWER : master list of abilities
CREATE TABLE superpower (
    power_id    INT AUTO_INCREMENT PRIMARY KEY,
    power_name  VARCHAR(60) NOT NULL UNIQUE,
    category    ENUM('Physical','Energy','Mental','Technology','Elemental') NOT NULL,
    description VARCHAR(200)
);

-- 6. HERO_POWER : many-to-many between superhero and superpower
CREATE TABLE hero_power (
    hero_id     INT     NOT NULL,
    power_id    INT     NOT NULL,
    power_level TINYINT NOT NULL CHECK (power_level BETWEEN 1 AND 10),
    PRIMARY KEY (hero_id, power_id),
    FOREIGN KEY (hero_id)  REFERENCES superhero(hero_id)  ON DELETE CASCADE,
    FOREIGN KEY (power_id) REFERENCES superpower(power_id) ON DELETE CASCADE
);

-- 7. VILLAIN
CREATE TABLE villain (
    villain_id   INT AUTO_INCREMENT PRIMARY KEY,
    villain_name VARCHAR(60)  NOT NULL UNIQUE,
    real_name    VARCHAR(100) NOT NULL DEFAULT 'Unknown',
    base_city_id INT          NULL,
    threat_level TINYINT      NOT NULL CHECK (threat_level BETWEEN 1 AND 10),
    status       ENUM('At Large','Captured','Defeated') NOT NULL DEFAULT 'At Large',
    main_ability VARCHAR(100),
    FOREIGN KEY (base_city_id) REFERENCES city(city_id) ON DELETE SET NULL
);

-- 8. MISSION : objective, where, against whom
CREATE TABLE mission (
    mission_id  INT AUTO_INCREMENT PRIMARY KEY,
    title       VARCHAR(100) NOT NULL,
    objective   VARCHAR(255) NOT NULL,
    city_id     INT          NOT NULL,
    location_id INT          NULL,
    villain_id  INT          NULL,   -- NULL for patrols / rescue drills
    priority    ENUM('Low','Medium','High','Critical') NOT NULL DEFAULT 'Medium',
    status      ENUM('Planned','In Progress','Completed','Failed','Aborted')
                NOT NULL DEFAULT 'Planned',
    start_date  DATE NOT NULL,
    end_date    DATE NULL,
    CHECK (end_date IS NULL OR end_date >= start_date),
    FOREIGN KEY (city_id)     REFERENCES city(city_id),
    FOREIGN KEY (location_id) REFERENCES location(location_id) ON DELETE SET NULL,
    FOREIGN KEY (villain_id)  REFERENCES villain(villain_id)   ON DELETE SET NULL
);

-- 9. MISSION_ASSIGNMENT : many heroes per mission AND many missions per hero.
--    Also stores each hero's role, outcome and reward for that mission.
CREATE TABLE mission_assignment (
    mission_id    INT NOT NULL,
    hero_id       INT NOT NULL,
    role          ENUM('Leader','Fighter','Support','Scout','Rescuer') NOT NULL,
    outcome       ENUM('Pending','Success','Partial','Failure') NOT NULL DEFAULT 'Pending',
    reward_points INT NOT NULL DEFAULT 0 CHECK (reward_points >= 0),
    PRIMARY KEY (mission_id, hero_id),
    FOREIGN KEY (mission_id) REFERENCES mission(mission_id)   ON DELETE CASCADE,
    FOREIGN KEY (hero_id)    REFERENCES superhero(hero_id)    ON DELETE CASCADE
);

-- 10. INJURY : an injury happens to a hero DURING a specific assignment,
--     so it references the composite key of mission_assignment.
CREATE TABLE injury (
    injury_id     INT AUTO_INCREMENT PRIMARY KEY,
    mission_id    INT          NOT NULL,
    hero_id       INT          NOT NULL,
    injury_type   VARCHAR(100) NOT NULL,
    severity      ENUM('Minor','Moderate','Severe','Critical') NOT NULL,
    injury_date   DATE NOT NULL,
    recovery_date DATE NULL,
    CHECK (recovery_date IS NULL OR recovery_date >= injury_date),
    FOREIGN KEY (mission_id, hero_id)
        REFERENCES mission_assignment(mission_id, hero_id) ON DELETE CASCADE
);

-- =====================================================================
-- PART 2: SAMPLE DATA
-- =====================================================================

INSERT INTO city (city_name, country, population, crime_level) VALUES
('Aurora City',     'Valdoria',         2400000, 'High'),
('Steel Harbor',    'Valdoria',         1500000, 'Critical'),
('Neon Bay',        'Kestrel Republic', 3100000, 'Medium'),
('Crimson Heights', 'Kestrel Republic',  900000, 'High'),
('Iron Valley',     'Valdoria',          600000, 'Low');

INSERT INTO location (city_id, location_name, location_type, security_level) VALUES
(1, 'Aurora General Hospital',  'Hospital',    4),
(1, 'Aurora National Museum',   'Museum',      3),
(2, 'Steel Harbor Docks',       'Harbor',      3),
(2, 'Harbor Power Plant',       'Power Plant', 5),
(3, 'Neon Bay Airport',         'Airport',     5),
(3, 'First Bay Bank',           'Bank',        4),
(4, 'Crimson Heights High',     'School',      2),
(5, 'Iron Valley Dam',          'Government',  5);

INSERT INTO team (team_name, formed_date, base_city_id) VALUES
('Guardians of Dawn', '2020-03-15', 1),
('Storm Division',    '2021-07-01', 2),
('Night Watch',       '2019-11-20', 3);

INSERT INTO superhero (hero_name, real_name, gender, date_of_birth, team_id, home_city_id, status, joined_date) VALUES
('Solaris',     'Maya Rao',       'F', '1994-05-12', 1, 1, 'Active',  '2020-03-15'),
('Ironclad',    'Daniel Okoye',   'M', '1990-09-03', 1, 1, 'Active',  '2020-03-15'),
('Tempest',     'Lena Fischer',   'F', '1996-01-27', 2, 2, 'Active',  '2021-07-01'),
('Frostbite',   'Arjun Mehta',    'M', '1992-12-08', 2, 2, 'Injured', '2021-07-10'),
('Shadowveil',  'Kira Tanaka',    'F', '1993-04-19', 3, 3, 'Active',  '2019-11-20'),
('Quickshift',  'Omar Haddad',    'M', '1998-08-30', 3, 3, 'Active',  '2020-02-02'),
('Mindforge',   'Sofia Alvarez',  'F', '1989-06-15', 1, 4, 'Active',  '2020-05-18'),
('Titan',       'Viktor Petrov',  'M', '1985-02-21', 2, 5, 'Retired', '2021-07-01'),
('Pulse',       'Aisha Khan',     'F', '1999-10-05', 3, 3, 'Active',  '2022-01-10'),
('Echo',        'Noah Bennett',   'M', '1995-03-11', NULL, 1, 'Active', '2022-06-25');

INSERT INTO superpower (power_name, category, description) VALUES
('Super Strength',       'Physical',   'Lifts and withstands extreme weight'),
('Flight',               'Physical',   'Unaided aerial movement'),
('Energy Blasts',        'Energy',     'Projects concentrated energy beams'),
('Invisibility',         'Physical',   'Becomes unseen at will'),
('Telepathy',            'Mental',     'Reads and projects thoughts'),
('Ice Manipulation',     'Elemental',  'Creates and shapes ice'),
('Weather Control',      'Elemental',  'Commands storms, wind and lightning'),
('Super Speed',          'Physical',   'Moves at extreme velocity'),
('Powered Armor',        'Technology', 'Wears an advanced armored suit'),
('Healing Factor',       'Physical',   'Recovers rapidly from wounds'),
('Electromagnetic Pulse','Technology', 'Disables electronics nearby'),
('Sound Manipulation',   'Energy',     'Controls sound waves');

INSERT INTO hero_power (hero_id, power_id, power_level) VALUES
(1,2,9),(1,3,10),(2,1,8),(2,9,10),(3,7,10),(3,2,7),(4,6,9),(5,4,9),
(5,8,6),(6,8,10),(7,5,10),(8,1,10),(8,10,7),(9,11,8),(9,3,6),(10,12,7);

INSERT INTO villain (villain_name, real_name, base_city_id, threat_level, status, main_ability) VALUES
('Doctor Entropy', 'Victor Hale',   2, 9, 'At Large', 'Time-decay beams'),
('Venom Queen',    'Selene Cross',  1, 7, 'Captured', 'Toxin control'),
('The Puppeteer',  'Unknown',       3, 8, 'At Large', 'Mind control'),
('Rustjaw',        'Gordon Pike',   2, 5, 'Defeated', 'Corrosive acid'),
('Blackout',       'Elias Ward',    4, 6, 'At Large', 'Power-grid drain'),
('Crimson Baron',  'Alaric Voss',   4, 9, 'At Large', 'Gravity control'),
('Cinder',         'Rhea Dalton',   5, 4, 'Captured', 'Pyrokinesis');

INSERT INTO mission (title, objective, city_id, location_id, villain_id, priority, status, start_date, end_date) VALUES
('Hospital Siege',          'Free hostages held at Aurora General Hospital',        1, 1, 2, 'Critical','Completed',  '2025-01-14','2025-01-15'),
('Museum Heist Stop',       'Prevent theft of the Dawn Crown artifact',             1, 2, 2, 'High',    'Completed',  '2025-02-20','2025-02-20'),
('Dock Acid Spill',         'Contain acid attack and capture Rustjaw',              2, 3, 4, 'High',    'Completed',  '2025-03-05','2025-03-06'),
('Power Plant Meltdown',    'Stop Doctor Entropy from sabotaging the reactor',      2, 4, 1, 'Critical','Failed',     '2025-04-18','2025-04-19'),
('Airport Mind Hijack',     'Break the Puppeteer''s control over airport staff',    3, 5, 3, 'Critical','Completed',  '2025-05-22','2025-05-23'),
('Bank Blackout Defense',   'Stop Blackout draining the bank vault systems',        3, 6, 5, 'High',    'Completed',  '2025-06-30','2025-06-30'),
('School Evacuation',       'Evacuate students during a gravity attack',            4, 7, 6, 'Critical','Completed',  '2025-08-12','2025-08-12'),
('Dam Wildfire Containment','Contain fires started by Cinder near the dam',         5, 8, 7, 'Medium',  'Completed',  '2025-09-09','2025-09-10'),
('Operation Entropy Rematch','Locate and defeat Doctor Entropy',                    2, 4, 1, 'Critical','In Progress','2026-11-20', NULL),
('Crimson Baron Takedown',  'Plan and execute capture of the Crimson Baron',        4, NULL,6,'Critical','Planned',    '2026-12-20', NULL),
('Harbor Night Patrol',     'Routine overnight patrol of the docks',                2, 3, NULL,'Low',   'Completed',  '2026-10-01','2026-10-01'),
('Neon Bay Rescue Drill',   'Joint rescue training at the airport',                 3, 5, NULL,'Low',   'Completed',  '2026-11-05','2026-11-05');

INSERT INTO mission_assignment (mission_id, hero_id, role, outcome, reward_points) VALUES
(1,1,'Leader','Success',500),(1,2,'Fighter','Success',400),(1,7,'Support','Success',350),
(2,1,'Fighter','Success',300),(2,10,'Scout','Success',200),
(3,3,'Leader','Success',450),(3,4,'Fighter','Success',450),(3,8,'Fighter','Success',400),
(4,3,'Leader','Failure',0),(4,4,'Fighter','Failure',0),(4,2,'Support','Failure',50),
(5,7,'Leader','Success',600),(5,5,'Scout','Success',500),(5,6,'Rescuer','Success',450),(5,9,'Fighter','Success',450),
(6,9,'Leader','Success',400),(6,6,'Fighter','Partial',200),
(7,7,'Leader','Success',500),(7,1,'Rescuer','Success',450),
(8,3,'Support','Success',300),(8,2,'Fighter','Success',300),
(9,3,'Leader','Pending',0),(9,2,'Fighter','Pending',0),(9,1,'Support','Pending',0),
(11,3,'Scout','Success',100),(11,4,'Support','Success',100),
(12,5,'Leader','Success',150),(12,6,'Support','Success',150),(12,9,'Support','Success',150);

INSERT INTO injury (mission_id, hero_id, injury_type, severity, injury_date, recovery_date) VALUES
(4,4,'Radiation burns',  'Severe',  '2025-04-19', NULL),
(4,2,'Fractured ribs',   'Moderate','2025-04-19', '2025-05-20'),
(4,3,'Concussion',       'Minor',   '2025-04-19', '2025-04-26'),
(1,1,'Bullet graze',     'Minor',   '2025-01-14', '2025-01-18'),
(6,6,'Sprained ankle',   'Minor',   '2025-06-30', '2025-07-05'),
(3,8,'Acid burns',       'Moderate','2025-03-05', '2025-03-30'),
(5,9,'Neural overload',  'Moderate','2025-05-22', '2025-06-10'),
(1,7,'Mental exhaustion','Minor',   '2025-01-15', '2025-01-17');

-- A view the application uses for the main "mission history" report
CREATE VIEW v_mission_history AS
SELECT m.mission_id, m.title, c.city_name, m.status AS mission_status,
       h.hero_id, h.hero_name, ma.role, ma.outcome, ma.reward_points
FROM mission m
JOIN city c               ON c.city_id = m.city_id
JOIN mission_assignment ma ON ma.mission_id = m.mission_id
JOIN superhero h          ON h.hero_id = ma.hero_id;

-- =====================================================================
-- PART 3: SQL QUERIES (25) + TRANSACTION
-- =====================================================================

-- ---- Basic SELECT, WHERE, ORDER BY, DISTINCT -------------------------

-- Q1. All active heroes, longest-serving first
SELECT hero_name, real_name, joined_date
FROM superhero WHERE status = 'Active' ORDER BY joined_date;

-- Q2. Distinct cities that have had at least one mission
SELECT DISTINCT c.city_name
FROM mission m JOIN city c ON c.city_id = m.city_id;

-- Q3. Dangerous villains still at large (threat >= 7), most dangerous first
SELECT villain_name, threat_level, main_ability
FROM villain WHERE threat_level >= 7 AND status = 'At Large'
ORDER BY threat_level DESC;

-- Q4. Heroes born after 1995
SELECT hero_name, date_of_birth FROM superhero
WHERE date_of_birth > '1995-12-31' ORDER BY date_of_birth;

-- Q5. Missions that started in 2025
SELECT title, start_date, status FROM mission
WHERE start_date BETWEEN '2025-01-01' AND '2025-12-31' ORDER BY start_date;

-- ---- Aggregate functions ---------------------------------------------

-- Q6. Number of heroes per team (LEFT JOIN keeps empty teams)
SELECT t.team_name, COUNT(h.hero_id) AS total_heroes
FROM team t LEFT JOIN superhero h ON h.team_id = t.team_id
GROUP BY t.team_id, t.team_name;

-- Q7. Total reward points earned by each hero
SELECT h.hero_name, SUM(ma.reward_points) AS total_rewards
FROM superhero h JOIN mission_assignment ma ON ma.hero_id = h.hero_id
GROUP BY h.hero_id, h.hero_name ORDER BY total_rewards DESC;

-- Q8. MIN / MAX / AVG villain threat level
SELECT MIN(threat_level) AS lowest, MAX(threat_level) AS highest,
       ROUND(AVG(threat_level),2) AS average
FROM villain;

-- Q9. Missions by status
SELECT status, COUNT(*) AS total FROM mission GROUP BY status;

-- ---- GROUP BY + HAVING -----------------------------------------------

-- Q10. Heroes who took part in 4 or more missions
SELECT h.hero_name, COUNT(*) AS missions_done
FROM superhero h JOIN mission_assignment ma ON ma.hero_id = h.hero_id
GROUP BY h.hero_id, h.hero_name HAVING COUNT(*) >= 4;

-- Q11. Cities that have had more than one mission
SELECT c.city_name, COUNT(*) AS mission_count
FROM mission m JOIN city c ON c.city_id = m.city_id
GROUP BY c.city_id, c.city_name HAVING COUNT(*) > 1;

-- ---- Joins -----------------------------------------------------------

-- Q12. Full mission history (4 tables joined)
SELECT m.title, c.city_name, h.hero_name, ma.role, ma.outcome
FROM mission m
JOIN city c ON c.city_id = m.city_id
JOIN mission_assignment ma ON ma.mission_id = m.mission_id
JOIN superhero h ON h.hero_id = ma.hero_id
ORDER BY m.start_date, m.title;

-- Q13. Every hero with all their powers on one row
SELECT h.hero_name,
       GROUP_CONCAT(CONCAT(sp.power_name,' (',hp.power_level,')') SEPARATOR ', ') AS powers
FROM superhero h
JOIN hero_power hp ON hp.hero_id = h.hero_id
JOIN superpower sp ON sp.power_id = hp.power_id
GROUP BY h.hero_id, h.hero_name;

-- Q14. Every mission with its villain (LEFT JOIN keeps villain-less missions)
SELECT m.title, COALESCE(v.villain_name,'No villain') AS villain, m.status
FROM mission m LEFT JOIN villain v ON v.villain_id = m.villain_id;

-- Q15. Missions that have no heroes assigned yet
SELECT m.title, m.status
FROM mission m LEFT JOIN mission_assignment ma ON ma.mission_id = m.mission_id
WHERE ma.hero_id IS NULL;

-- ---- Subqueries ------------------------------------------------------

-- Q16. Heroes who have any power at level 10
SELECT hero_name FROM superhero
WHERE hero_id IN (SELECT hero_id FROM hero_power WHERE power_level = 10);

-- Q17. Heroes whose total rewards beat the average hero's total
SELECT h.hero_name, SUM(ma.reward_points) AS total
FROM superhero h JOIN mission_assignment ma ON ma.hero_id = h.hero_id
GROUP BY h.hero_id, h.hero_name
HAVING SUM(ma.reward_points) >
       (SELECT AVG(t.s) FROM (SELECT SUM(reward_points) AS s
                              FROM mission_assignment GROUP BY hero_id) t);

-- Q18. Teammates: all heroes who worked on a mission together with Solaris
SELECT DISTINCT h.hero_name
FROM mission_assignment ma JOIN superhero h ON h.hero_id = ma.hero_id
WHERE ma.mission_id IN (SELECT ma2.mission_id FROM mission_assignment ma2
                        JOIN superhero s ON s.hero_id = ma2.hero_id
                        WHERE s.hero_name = 'Solaris')
  AND h.hero_name <> 'Solaris';

-- Q19. Heroes who have never been injured
SELECT hero_name FROM superhero h
WHERE NOT EXISTS (SELECT 1 FROM injury i WHERE i.hero_id = h.hero_id);

-- ---- Multi-table analysis --------------------------------------------

-- Q20. Injury report with recovery time in days
SELECT h.hero_name, m.title, i.injury_type, i.severity,
       IFNULL(DATEDIFF(i.recovery_date, i.injury_date),'Still recovering') AS days_to_recover
FROM injury i
JOIN superhero h ON h.hero_id = i.hero_id
JOIN mission m   ON m.mission_id = i.mission_id
ORDER BY i.injury_date;

-- Q21. Mission success count per team
SELECT t.team_name,
       SUM(ma.outcome = 'Success') AS successes,
       SUM(ma.outcome = 'Failure') AS failures
FROM team t
JOIN superhero h ON h.team_id = t.team_id
JOIN mission_assignment ma ON ma.hero_id = h.hero_id
GROUP BY t.team_id, t.team_name;

-- Q22. Protected locations ranked by number of missions
SELECT l.location_name, c.city_name, COUNT(m.mission_id) AS missions
FROM location l
JOIN city c ON c.city_id = l.city_id
LEFT JOIN mission m ON m.location_id = l.location_id
GROUP BY l.location_id, l.location_name, c.city_name
ORDER BY missions DESC;

-- ---- UPDATE and DELETE -----------------------------------------------

-- Q23. Frostbite has recovered: close his injury and set him Active again
UPDATE injury SET recovery_date = '2026-12-01' WHERE injury_id = 1;
UPDATE superhero SET status = 'Active' WHERE hero_name = 'Frostbite';

-- Q24. Add a throw-away aborted mission, then delete aborted missions
--      that never had heroes assigned
INSERT INTO mission (title, objective, city_id, priority, status, start_date)
VALUES ('Cancelled Test Mission','Created by mistake',1,'Low','Aborted','2026-12-01');
DELETE FROM mission
WHERE status = 'Aborted'
  AND mission_id NOT IN (SELECT mission_id FROM mission_assignment);

-- ---- TRANSACTION -----------------------------------------------------

-- Q25. Close Mission 9 atomically: mark outcomes + rewards, finish the mission
--      and mark the villain defeated. Either ALL steps happen or NONE do.
START TRANSACTION;

UPDATE mission_assignment
   SET outcome = 'Success', reward_points = 700
 WHERE mission_id = 9;

UPDATE mission
   SET status = 'Completed', end_date = '2026-12-04'
 WHERE mission_id = 9;

UPDATE villain
   SET status = 'Defeated'
 WHERE villain_id = (SELECT villain_id FROM mission WHERE mission_id = 9);

-- Check the result before making it permanent
SELECT m.title, m.status, v.villain_name, v.status AS villain_status
FROM mission m JOIN villain v ON v.villain_id = m.villain_id
WHERE m.mission_id = 9;

COMMIT;          -- use ROLLBACK; instead of COMMIT; to undo everything above
