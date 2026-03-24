from flask import Blueprint, request, jsonify
from flask_cors import cross_origin
from db import get_db
from reportlab.lib.pagesizes import A4
from reportlab.pdfgen import canvas
from flask import send_file
import io

admin_bp = Blueprint("admin", __name__)

# ============================
# MONTHLY SUMMARY
# ============================
@admin_bp.route("/summary/<month>", methods=["GET"])
@cross_origin()
def monthly_summary(month):
    db = get_db()
    cur = db.cursor()

    cur.execute("""
        SELECT 
            u.id,
            u.name,
            COUNT(a.id) FILTER (WHERE a.out_time IS NOT NULL) AS present,
            COUNT(a.id) FILTER (
                WHERE a.quick_out_reason IS NOT NULL
                AND a.admin_approved = FALSE
            ) AS quick_pending
        FROM users u
        LEFT JOIN attendance a
            ON u.id = a.user_id
            AND to_char(a.date, 'YYYY-MM') = %s
        GROUP BY u.id
        ORDER BY u.name
    """, (month,))

    rows = cur.fetchall()
    cur.close()
    db.close()
    return jsonify(rows)


# ============================
# PENDING QUICK OUTS
# ============================
@admin_bp.route("/quick-outs", methods=["GET"])
@cross_origin()
def pending_quick_outs():
    db = get_db()
    cur = db.cursor()

    cur.execute("""
        SELECT a.id, u.name, a.date, a.quick_out_reason
        FROM attendance a
        JOIN users u ON u.id = a.user_id
        WHERE a.quick_out_reason IS NOT NULL
          AND a.admin_approved = FALSE
    """)

    rows = cur.fetchall()
    cur.close()
    db.close()
    return jsonify(rows)


# ============================
# APPROVE / REJECT QUICK OUT
# ============================
@admin_bp.route("/approve", methods=["POST"])
@cross_origin()
def approve_quick_out():
    data = request.get_json()
    attendance_id = data["attendanceId"]
    approve = data["approve"]

    db = get_db()
    cur = db.cursor()

    if approve:
        cur.execute("""
            UPDATE attendance
            SET admin_approved = TRUE
            WHERE id = %s
        """, (attendance_id,))
    else:
        cur.execute("""
            UPDATE attendance
            SET out_time = NULL,
                quick_out_reason = NULL,
                admin_approved = NULL,
                status = 'IN'
            WHERE id = %s
        """, (attendance_id,))

    db.commit()
    cur.close()
    db.close()
    return jsonify({"success": True})


# ============================
# ADD HOLIDAY
# ============================
@admin_bp.route("/holiday", methods=["POST"])
@cross_origin()
def add_holiday():
    data = request.get_json()
    db = get_db()
    cur = db.cursor()

    cur.execute("""
        INSERT INTO holidays (date)
        VALUES (%s)
        ON CONFLICT (date) DO NOTHING
    """, (data["date"],))

    db.commit()
    cur.close()
    db.close()
    return jsonify({"success": True})

@admin_bp.route("/export/pdf/<month>", methods=["GET"])
@cross_origin()
def export_monthly_pdf(month):
    db = get_db()
    cur = db.cursor()

    cur.execute("""
        SELECT
            u.name,
            a.date,
            a.in_time,
            a.out_time,
            a.quick_out_reason,
            a.admin_approved,
            h.date AS holiday
        FROM users u
        LEFT JOIN attendance a
            ON u.id = a.user_id
            AND to_char(a.date, 'YYYY-MM') = %s
        LEFT JOIN holidays h
            ON h.date = a.date
        ORDER BY u.name, a.date
    """, (month,))

    rows = cur.fetchall()
    cur.close()
    db.close()

    buffer = io.BytesIO()
    pdf = canvas.Canvas(buffer, pagesize=A4)
    width, height = A4

    y = height - 40
    pdf.setFont("Helvetica-Bold", 14)
    pdf.drawString(40, y, f"Attendance Report - {month}")
    y -= 30

    pdf.setFont("Helvetica", 10)

    for r in rows:
        name = r["name"]
        date = r["date"]
        in_time = r["in_time"]
        out_time = r["out_time"]
        reason = r["quick_out_reason"]
        approved = r["admin_approved"]
        holiday = r["holiday"]

        if holiday:
            status = "HOLIDAY"
        elif in_time and out_time and not reason:
            status = "PRESENT"
        elif reason and approved:
            status = "QUICK OUT (APPROVED)"
        elif reason and not approved:
            status = "QUICK OUT (PENDING)"
        else:
            status = "ABSENT"

        line = f"{name} | {date} | {status}"

        if y < 40:
            pdf.showPage()
            pdf.setFont("Helvetica", 10)
            y = height - 40

        pdf.drawString(40, y, line)
        y -= 15

    pdf.save()
    buffer.seek(0)

    return send_file(
        buffer,
        as_attachment=True,
        download_name=f"attendance_{month}.pdf",
        mimetype="application/pdf"
    )
