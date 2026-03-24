from flask import Blueprint, request, jsonify
from flask_cors import cross_origin
from db import get_db
from models.face_model import extract_embedding, verify_faces
import numpy as np
import ast

face_bp = Blueprint("face", __name__)

@face_bp.route("/enroll", methods=["POST", "OPTIONS"])
@cross_origin()
def enroll():
    if request.method == "OPTIONS":
        return "", 200

    email = request.form.get("email")
    image_bytes = request.files["face"].read()

    embedding = extract_embedding(image_bytes)
    if embedding is None:
        return jsonify({"success": False, "message": "Face not detected"})

    conn = get_db()
    cur = conn.cursor()

    try:
        cur.execute(
            "UPDATE users SET face_embedding = %s WHERE email = %s",
            (embedding.tolist(), email)
        )
        conn.commit()
        return jsonify({"success": True})

    except Exception as e:
        conn.rollback()
        print("ENROLL ERROR:", e)
        return jsonify({"success": False, "error": str(e)}), 500

    finally:
        cur.close()
        conn.close()


@face_bp.route("/verify", methods=["POST", "OPTIONS"])
@cross_origin()
def verify():
    if request.method == "OPTIONS":
        return "", 200

    email = request.form.get("email")
    image_bytes = request.files["face"].read()

    new_emb = extract_embedding(image_bytes)
    if new_emb is None:
        return jsonify({"match": False, "message": "Face not detected"})

    conn = get_db()
    cur = conn.cursor()

    try:
        cur.execute("SELECT face_embedding FROM users WHERE email = %s", (email,))
        row = cur.fetchone()

        print("DEBUG DB row:", row)

        if not row or row["face_embedding"] is None:
            return jsonify({"match": False, "message": "No face enrolled"})

        # 🔥 FIX: Convert string to list
        stored_list = ast.literal_eval(row["face_embedding"])
        stored_emb = np.array(stored_list, dtype="float32")

        match, similarity = verify_faces(stored_emb, new_emb)

        print("DEBUG similarity:", similarity)

        return jsonify({
            "match": bool(match),
            "similarity": float(similarity),
            "threshold": 0.70
        })

    except Exception as e:
        print("FACE VERIFY ERROR:", e)
        return jsonify({"match": False, "error": str(e)}), 500

    finally:
        cur.close()
        conn.close()
