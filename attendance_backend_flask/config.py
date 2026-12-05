import os
from dotenv import load_dotenv

load_dotenv()

_raw_db_url = os.environ.get("DATABASE_URL")
if _raw_db_url and _raw_db_url.startswith("postgres://"):
    _raw_db_url = _raw_db_url.replace("postgres://", "postgresql://", 1)

DATABASE_URL = _raw_db_url

DB_CONFIG = {
    "host": os.environ.get("DB_HOST", "localhost"),
    "port": int(os.environ.get("DB_PORT", 5433)),
    "database": os.environ.get("DB_NAME", "attendance_db"),
    "user": os.environ.get("DB_USER", "postgres"),
    "password": os.environ.get("DB_PASSWORD", "postgres"),
}

DB_SSLMODE = os.environ.get("DB_SSLMODE")
