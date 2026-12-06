from flask import Blueprint, request, jsonify
from flask_cors import cross_origin
from db import get_db
from models.face_model import (
    FACE_MATCH_THRESHOLD,
    extract_embedding,
    verify_faces,
)
import numpy as np
import ast
import json

face_bp = Blueprint("face", __name__)


def _parse_embedding(raw):
    """Parse stored embedding from JSON list, Python list string, or PG '{...}' array string."""
    if isinstance(raw, (list, tuple)):
        return np.array(raw, dtype="float32")
    s = str(raw).strip()
    if s.startswith("{") and s.endswith("}"):
        # Preserve exact element order (ast.literal_eval would turn '{...}' into an unordered set)
        values = [float(x) for x in s[1:-1].split(",") if x.strip()]
        return np.array(values, dtype="float32")
    try:
        return np.array(json.loads(s), dtype="float32")
    except Exception:
        return np.array(ast.literal_eval(s), dtype="float32")

@face_bp.route("/enroll", methods=["POST", "OPTIONS"])
@cross_origin()
def enroll():
    if request.method == "OPTIONS":
        return "", 200

    email = (request.form.get("email") or "").strip().lower()
    if not email or "face" not in request.files:
        return jsonify({"success": False, "message": "Email and face image are required"}), 400

    image_bytes = request.files["face"].read()

    embedding = extract_embedding(image_bytes)
    if embedding is None:
        return jsonify({"success": False, "message": "Face not detected"}), 400

    conn = get_db()
    cur = conn.cursor()

    try:
        cur.execute(
            "UPDATE users SET face_embedding = %s WHERE LOWER(email) = LOWER(%s)",
            (json.dumps(embedding.tolist()), email)
        )
        if cur.rowcount == 0:
            return jsonify({"success": False, "message": "User not found"}), 404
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

    email = (request.form.get("email") or "").strip().lower()
    if not email or "face" not in request.files:
        return jsonify({"match": False, "message": "Email and face image are required"}), 400

    image_bytes = request.files["face"].read()

    conn = get_db()
    cur = conn.cursor()

    try:
        cur.execute("SELECT face_embedding FROM users WHERE LOWER(email) = LOWER(%s)", (email,))
        row = cur.fetchone()

        if not row or row["face_embedding"] is None:
            return jsonify({"match": False, "message": "No face enrolled"})

        new_emb = extract_embedding(image_bytes)
        if new_emb is None:
            return jsonify({"match": False, "message": "Face not detected"})

        # Convert stored embedding to ordered float32 vector
        stored_emb = _parse_embedding(row["face_embedding"])

        if stored_emb.shape != new_emb.shape:
            return jsonify({
                "match": False,
                "reEnrollRequired": True,
                "message": "Face model updated. Please re-enroll your face.",
            }), 409

        match, similarity = verify_faces(stored_emb, new_emb)

        return jsonify({
            "match": bool(match),
            "similarity": float(similarity),
            "threshold": FACE_MATCH_THRESHOLD,
        })

    except Exception as e:
        print("FACE VERIFY ERROR:", e)
        return jsonify({"match": False, "error": str(e)}), 500

    finally:
        cur.close()
        conn.close()
