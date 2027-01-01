CREATE TABLE IF NOT EXISTS signups (
  email TEXT PRIMARY KEY,
  agreed_to TEXT NOT NULL,
  agreed_at TEXT NOT NULL
);
