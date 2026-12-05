from flask import Blueprint, request, jsonify
from flask_cors import cross_origin
from db import get_db
from datetime import datetime, timedelta
import math
import os

attendance_bp = Blueprint("attendance", __name__)

OFFICE_LAT = float(os.environ.get("OFFICE_LAT", 12.949629131538778))
OFFICE_LNG = float(os.environ.get("OFFICE_LNG", 80.13805413068768))
OFFICE_RADIUS_METERS = float(os.environ.get("OFFICE_RADIUS_METERS", 200))


def distance(lat1, lon1, lat2, lon2):
    R = 6371000
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dl = math.radians(lon2 - lon1)
    a = math.sin(dphi / 2) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(dl / 2) ** 2
    return R * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))


# ============================
# MARK ATTENDANCE
# ============================
@attendance_bp.route("/mark", methods=["POST", "OPTIONS"])
@cross_origin()
def mark():
    if request.method == "OPTIONS":
        return "", 200

    data = request.get_json()
    uid = data["userId"]
    lat = data["latitude"]
    lng = data["longitude"]
    reason = data.get("quickOutReason")

    if distance(lat, lng, OFFICE_LAT, OFFICE_LNG) > OFFICE_RADIUS_METERS:
        return jsonify({"success": False, "message": "Out of office range"})

    db = get_db()
    cur = db.cursor()

    try:
        cur.execute("""
            SELECT id, in_time, out_time
            FROM attendance
            WHERE user_id=%s AND date=CURRENT_DATE
            ORDER BY in_time DESC
            LIMIT 1
        """, (uid,))
        row = cur.fetchone()

        now = datetime.now()

        # FIRST IN
        if not row:
            cur.execute("""
                INSERT INTO attendance
                (user_id, in_time, latitude, longitude, date, status)
                VALUES (%s,%s,%s,%s,CURRENT_DATE,'IN')
            """, (uid, now, lat, lng))
            db.commit()
            return jsonify({"success": True, "type": "IN", "quickOut": False})

        attendance_id = row["id"]
        in_time = row["in_time"]
        out_time = row["out_time"]

        if out_time:
            return jsonify({"success": False, "message": "Already marked OUT today"})

        # QUICK OUT
        if (now - in_time) < timedelta(hours=3) and not reason:
            return jsonify({
                "success": False,
                "quickOut": True,
                "message": "Leaving within 3 hours requires reason"
            })

        # FINAL OUT
        cur.execute("""
            UPDATE attendance
            SET out_time=%s,
                quick_out_reason=%s,
                admin_approved=FALSE,
                status='OUT'
            WHERE id=%s
        """, (now, reason, attendance_id))
        db.commit()

        return jsonify({"success": True, "type": "OUT", "quickOut": False})

    except Exception as e:
        db.rollback()
        return jsonify({"success": False, "message": str(e)}), 500

    finally:
        cur.close()
        db.close()


# ============================
# USER SUMMARY (HOLIDAY AWARE)
# ============================
@attendance_bp.route("/user-summary/<int:user_id>", methods=["GET"])
@cross_origin()
def user_summary(user_id):
    db = get_db()
    cur = db.cursor()

    cur.execute("""
        WITH days AS (
            SELECT generate_series(
                date_trunc('month', CURRENT_DATE),
                CURRENT_DATE,
                interval '1 day'
            )::date AS date
        )
        SELECT
            COUNT(*)::int AS totalDays,
            COUNT(*) FILTER (
                WHERE h.date IS NULL
                AND a.in_time IS NOT NULL
                AND (a.quick_out_reason IS NULL OR a.admin_approved = TRUE)
            )::int AS present,
            COUNT(*) FILTER (
                WHERE a.quick_out_reason IS NOT NULL
                AND a.admin_approved = FALSE
            )::int AS quickOutPending,
            COUNT(*) FILTER (
                WHERE a.quick_out_reason IS NOT NULL
                AND a.admin_approved = TRUE
            )::int AS quickOutApproved,
            COUNT(*) FILTER (WHERE h.date IS NOT NULL)::int AS holidays,
            COUNT(*) FILTER (
                WHERE h.date IS NULL
                AND a.in_time IS NULL
            )::int AS absent
        FROM days d
        LEFT JOIN attendance a
            ON a.date = d.date AND a.user_id = %s
        LEFT JOIN holidays h
            ON h.date = d.date
    """, (user_id,))

    row = cur.fetchone()
    cur.close()
    db.close()
    return jsonify(row)
