# Attendance Monitor

A full-stack attendance monitoring application featuring **face recognition** (DeepFace `Facenet512` + `RetinaFace`), **GPS geofencing** (200 m office radius), **quick-out approval workflows**, **holiday-aware summaries**, and **PDF report exports**.

## Project Structure

```text
attendencer_monitor/
├── attendance_backend_flask/   # Primary REST API (Flask + PostgreSQL + DeepFace + ReportLab)
├── attendence_app/             # Flutter client (Android, iOS, Web, Desktop)
└── project_backend/            # Legacy Node.js / Express + SQLite prototype
```

> **Note:** The active Flutter app connects to `attendance_backend_flask/`. `project_backend/` is an earlier SQLite prototype.

---

## Prerequisites

Make sure the following tools are installed before initializing the project:

- **Git**
- **Python 3.10+**
- **PostgreSQL** (default config uses port `5433`)
- **Flutter SDK** (Dart SDK `^3.9.2`)
- **Android Studio / Xcode / Chrome** (depending on your Flutter target platform)

---

## 1. Clone the Repository

```bash
git clone https://github.com/Kamalesh37/Attendence_App.git
cd Attendence_App
```

---

## 2. Database Setup & Initialization (PostgreSQL)

1. Start your PostgreSQL server and create a database named `attendance_db`:

   ```sql
   CREATE DATABASE attendance_db;
   ```

2. Connect to `attendance_db` and run the schema initialization SQL:

   ```sql
   CREATE TABLE IF NOT EXISTS users (
       id SERIAL PRIMARY KEY,
       name TEXT NOT NULL,
       email TEXT UNIQUE NOT NULL,
       password TEXT NOT NULL,
       role TEXT NOT NULL DEFAULT 'user',
       face_embedding TEXT
   );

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

   CREATE TABLE IF NOT EXISTS holidays (
       date DATE PRIMARY KEY,
       name TEXT,
       type TEXT DEFAULT 'GOVT'
   );
   ```

3. *(Optional)* Seed an initial admin account for logging into the Admin Dashboard:

   ```sql
   INSERT INTO users (name, email, password, role)
   VALUES ('Admin', 'admin@example.com', 'admin123', 'admin')
   ON CONFLICT (email) DO NOTHING;
   ```

4. Verify or update the database connection settings in [`attendance_backend_flask/config.py`](attendance_backend_flask/config.py):

   ```python
   DB_CONFIG = {
       "host": "localhost",
       "port": 5433,
       "database": "attendance_db",
       "user": "postgres",
       "password": "postgres"
   }
   ```

---

## 3. Backend Setup & Initialization (`attendance_backend_flask`)

1. Navigate to the Flask backend directory and create a Python virtual environment:

   **Windows (PowerShell):**
   ```powershell
   cd attendance_backend_flask
   python -m venv venv
   .\venv\Scripts\Activate.ps1
   ```

   **macOS / Linux:**
   ```bash
   cd attendance_backend_flask
   python3 -m venv venv
   source venv/bin/activate
   ```

2. Install the Python dependencies:

   ```bash
   pip install -r requirements.txt
   ```

3. Configure your office geofence coordinates (`OFFICE_LAT`, `OFFICE_LNG`) in [`attendance_backend_flask/routes/attendance.py`](attendance_backend_flask/routes/attendance.py). Attendance check-in/check-out enforces a **200-meter** radius and flags check-outs within **3 hours** of check-in as a **Quick Out** requiring admin approval.

4. Start the Flask server:

   ```bash
   python app.py
   ```

    The API will listen on `http://0.0.0.0:5000`.
    > On startup, `init_db()` creates missing PostgreSQL tables automatically and `start_background_warmup()` downloads/loads the lightweight OpenCV **YuNet** + **SFace** ONNX models (~37 MB on disk, ~175 MB total RAM).

### Running with Docker Desktop + Nginx + Supabase

1. Set your Supabase database password in `attendance_backend_flask/.env` (copy from [`.env.example`](attendance_backend_flask/.env.example)):

   ```env
   DB_HOST=aws-1-ap-northeast-1.pooler.supabase.com
   DB_PORT=5432
   DB_NAME=postgres
   DB_USER=postgres.jvxhhmyjljdkucngexrh
   DB_PASSWORD=YOUR_SUPABASE_DB_PASSWORD
   DB_SSLMODE=require
   ```

2. Make sure **Docker Desktop** is running, then build and start Nginx + Flask:

   ```bash
   cd attendance_backend_flask
   docker compose up -d --build
   ```

3. Verify the stack through Nginx (`http://localhost:5000/health` returns `{"status": "ok"}`). Nginx proxies port `5000` → `backend:5000`, and `backend` connects to Supabase over SSL (`DB_SSLMODE=require`).

---

## 4. Flutter App Setup & Initialization (`attendence_app`)

1. Navigate to the Flutter app directory and install packages:

   ```bash
   cd attendence_app
   flutter pub get
   ```

2. Configure the backend URL:
   - On startup, [`attendence_app/lib/config/api_config.dart`](attendence_app/lib/config/api_config.dart) (`ApiConfig.init()`) automatically fetches `api_url` from [`config.json`](config.json) on GitHub (`https://raw.githubusercontent.com/Kamalesh37/Attendence_App/main/config.json`) and caches it locally, so updating `config.json` on GitHub updates the app's Quick Tunnel URL without rebuilding the APK.
   - You can also override `CONFIG_URL` or `API_BASE_URL` via `--dart-define`:
     - **Android Emulator:** `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000`
     - **Web / Windows / iOS Simulator:** `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000`
   *(Also update `officeLat` and `officeLng` in `attendence_app/lib/screens/user_dashboard.dart` to match the backend.)*

3. Ensure a device/emulator is connected and run the app (e.g. `flutter run`).

   > **Android Permissions:** Camera (`CAMERA`) and fine location (`ACCESS_FINE_LOCATION`) permissions are configured in `attendence_app/android/app/src/main/AndroidManifest.xml` and must be granted on the device for face verification and geofenced attendance.
   >
   > **iOS Setup & Build (macOS + Xcode required):**
   > - Camera (`NSCameraUsageDescription`), photo library (`NSPhotoLibraryUsageDescription`), location (`NSLocationWhenInUseUsageDescription`), and local HTTP App Transport Security (`NSAppTransportSecurity`) are configured in `attendence_app/ios/Runner/Info.plist`, with `platform :ios, '13.0'` in `attendence_app/ios/Podfile`. *(Tighten `NSAppTransportSecurity` to HTTPS before App Store release.)*
   > - On macOS, run:
   >   ```bash
   >   cd attendence_app/ios
   >   pod install
   >   cd ..
   >   flutter run -d ios
   >   ```
   >   *(In Xcode, select your Apple Developer Signing Team and update the Bundle Identifier in `Runner.xcodeproj` before running on a physical iPhone/iPad.)*

---

## API Overview

Base URL: `http://<your-host>:5000`

| Area | Endpoint | Method | Description |
| --- | --- | --- | --- |
| Users | `/api/users/` | `POST` / `GET` | Register a new user or list all users |
| Users | `/api/users/login` | `POST` | Authenticate with email and password |
| Face | `/api/face/enroll` | `POST` | Upload face image (`face`) + `email` to store embedding |
| Face | `/api/face/verify` | `POST` | Verify face image against stored embedding |
| Attendance | `/api/attendence/mark` | `POST` | Mark `IN` or `OUT` within 200 m of office coordinates |
| Attendance | `/api/attendence/user-summary/<user_id>` | `GET` | Current month holiday-aware user attendance summary |
| Admin | `/api/admin/summary/<YYYY-MM>` | `GET` | Monthly attendance summary across all users |
| Admin | `/api/admin/quick-outs` | `GET` | List pending quick-out requests |
| Admin | `/api/admin/approve` | `POST` | Approve or reject a quick-out request |
| Admin | `/api/admin/holiday` | `POST` | Add a holiday date (`YYYY-MM-DD`) |
| Admin | `/api/admin/export/pdf/<YYYY-MM>` | `GET` | Download monthly attendance report as PDF |

---

## Legacy Backend (`project_backend` - Optional)

If you want to inspect or run the earlier Express + SQLite prototype:

```bash
cd project_backend
npm install
node server.js
```
