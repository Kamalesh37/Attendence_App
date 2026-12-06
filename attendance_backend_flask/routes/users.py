from flask import Blueprint, request, jsonify
from flask_cors import cross_origin
from db import get_db

users_bp = Blueprint("users", __name__)

# -------------------------
# Signup (Create User)
# -------------------------
@users_bp.route("/", methods=["POST", "GET", "OPTIONS"])
@cross_origin()
def users():
    if request.method == "OPTIONS":
        return "", 200

    conn = get_db()
    cur = conn.cursor()

    try:
        # Create user (Signup)
        if request.method == "POST":
            data = request.get_json(silent=True) or {}
            name = (data.get("name") or "").strip()
            email = (data.get("email") or "").strip().lower()
            password = (data.get("password") or "").strip()
            role = data.get("role", "user")

            if not name or not email or not password:
                return jsonify({
                    "success": False,
                    "message": "Name, email, and password are required"
                }), 400

            cur.execute("""
                SELECT id, name, email, role, face_embedding
                FROM users
                WHERE LOWER(email) = LOWER(%s)
            """, (email,))
            existing = cur.fetchone()

            if existing:
                # Allow retrying signup when an earlier user signup failed before face enrollment
                if existing["role"] != "admin" and existing["face_embedding"] is None:
                    cur.execute("""
                        UPDATE users
                        SET name = %s, password = %s
                        WHERE id = %s
                        RETURNING id, name, email, role
                    """, (name, password, existing["id"]))
                    user = cur.fetchone()
                    conn.commit()
                    return jsonify({
                        "success": True,
                        "id": user["id"],
                        "name": user["name"],
                        "email": user["email"],
                        "role": user["role"]
                    }), 200

                return jsonify({
                    "success": False,
                    "message": "An account with this email already exists. Please login."
                }), 409

            cur.execute("""
                INSERT INTO users (name, email, password, role)
                VALUES (%s, %s, %s, %s)
                RETURNING id, name, email, role
            """, (name, email, password, role))

            user = cur.fetchone()
            conn.commit()

            return jsonify({
                "success": True,
                "id": user["id"],
                "name": user["name"],
                "email": user["email"],
                "role": user["role"]
            }), 200

        # Get all users (Admin use)
        cur.execute("SELECT id, name, email, role FROM users")
        rows = cur.fetchall()
        return jsonify(rows), 200

    except Exception as e:
        conn.rollback()
        return jsonify({"success": False, "error": str(e)}), 500

    finally:
        cur.close()
        conn.close()


# -------------------------
# Login (Email + Password)
# -------------------------
@users_bp.route("/login", methods=["POST", "OPTIONS"])
@cross_origin()
def login():
    if request.method == "OPTIONS":
        return "", 200

    data = request.get_json(silent=True) or {}
    email = (data.get("email") or "").strip().lower()
    password = (data.get("password") or "").strip()

    if not email or not password:
        return jsonify({"success": False, "message": "Email and password are required"}), 400

    conn = get_db()
    cur = conn.cursor()

    try:
        cur.execute("""
            SELECT id, name, email, role
            FROM users
            WHERE LOWER(email) = LOWER(%s) AND password = %s
        """, (email, password))

        user = cur.fetchone()

        if not user:
            return jsonify({"success": False, "message": "Invalid credentials"}), 401

        return jsonify({
            "success": True,
            "id": user["id"],
            "name": user["name"],
            "email": user["email"],
            "role": user["role"]
        }), 200

    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500

    finally:
        cur.close()
        conn.close()
