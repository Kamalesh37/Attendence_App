from flask import Blueprint, request, jsonify
from flask_cors import cross_origin
from db import get_db

holidays_bp = Blueprint("holidays", __name__)

@holidays_bp.route("/", methods=["POST"])
@cross_origin()
def add_holiday():
    data = request.get_json()
    db = get_db()
    cur = db.cursor()
    cur.execute("""
        INSERT INTO holidays (date, name, type)
        VALUES (%s,%s,%s)
        ON CONFLICT (date) DO NOTHING
    """, (data["date"], data["name"], data.get("type","GOVT")))
    db.commit()
    return jsonify({"success": True})


@holidays_bp.route("/", methods=["GET"])
@cross_origin()
def get_holidays():
    db = get_db()
    cur = db.cursor()
    cur.execute("SELECT * FROM holidays ORDER BY date")
    return jsonify(cur.fetchall())
