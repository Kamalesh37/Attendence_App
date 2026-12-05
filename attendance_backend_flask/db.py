import threading
import psycopg2
from psycopg2.extras import RealDictCursor
from config import DATABASE_URL, DB_CONFIG, DB_SSLMODE

_init_lock = threading.Lock()
_db_initialized = False


def _create_connection():
    if DATABASE_URL:
        kwargs = {"cursor_factory": RealDictCursor}
        if DB_SSLMODE:
            kwargs["sslmode"] = DB_SSLMODE
        conn = psycopg2.connect(DATABASE_URL, **kwargs)
    else:
        kwargs = {
            "host": DB_CONFIG["host"],
            "port": DB_CONFIG["port"],
            "database": DB_CONFIG["database"],
            "user": DB_CONFIG["user"],
            "password": DB_CONFIG["password"],
            "cursor_factory": RealDictCursor,
        }
        if DB_SSLMODE:
            kwargs["sslmode"] = DB_SSLMODE
        conn = psycopg2.connect(**kwargs)
    conn.autocommit = True  # 🔥 THIS FIXES "DATA NOT VISIBLE"
    return conn


def init_db():
    """Create required tables if they do not exist (safe for fresh Render Postgres DBs)."""
    global _db_initialized
    if _db_initialized:
        return
    with _init_lock:
        if _db_initialized:
            return
        conn = _create_connection()
        cur = conn.cursor()
        try:
            cur.execute("""
                CREATE TABLE IF NOT EXISTS users (
                    id SERIAL PRIMARY KEY,
                    name TEXT NOT NULL,
                    email TEXT UNIQUE NOT NULL,
                    password TEXT NOT NULL,
                    role TEXT NOT NULL DEFAULT 'user',
                    face_embedding TEXT
                );
            """)
            cur.execute("""
                CREATE TABLE IF NOT EXISTS attendance (
                    id SERIAL PRIMARY KEY,
                    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                    in_time TIMESTAMP,
                    out_time TIMESTAMP,
                    latitude DOUBLE PRECISION,
                    longitude DOUBLE PRECISION,
                    date DATE NOT NULL DEFAULT CURRENT_DATE,
                    status TEXT,
                    quick_out_reason TEXT,
                    admin_approved BOOLEAN DEFAULT FALSE
                );
            """)
            cur.execute("""
                CREATE TABLE IF NOT EXISTS holidays (
                    date DATE PRIMARY KEY,
                    name TEXT,
                    type TEXT DEFAULT 'GOVT'
                );
            """)
            _db_initialized = True
        finally:
            cur.close()
            conn.close()


def get_db():
    if not _db_initialized:
        init_db()
    return _create_connection()
