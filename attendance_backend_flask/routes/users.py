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
            data = request.get_json()

            cur.execute("""
                INSERT INTO users (name, email, password, role)
                VALUES (%s, %s, %s, %s)
                RETURNING id, name, email, role
            """, (
                data["name"],
                data["email"],
                data["password"],
                data.get("role", "user")
            ))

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

    data = request.get_json()
    email = data["email"]
    password = data["password"]

    conn = get_db()
    cur = conn.cursor()

    try:
        cur.execute("""
            SELECT id, name, email, role
            FROM users
            WHERE email = %s AND password = %s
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
