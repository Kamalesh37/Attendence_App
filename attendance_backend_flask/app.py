import os
from flask import Flask, jsonify
from flask_cors import CORS
from db import init_db
from routes.users import users_bp
from routes.attendance import attendance_bp
from routes.admin import admin_bp
from routes.face import face_bp
from models.face_model import start_background_warmup

app = Flask(__name__)
app.url_map.strict_slashes = False

CORS(app, supports_credentials=True, origins="*")

app.register_blueprint(users_bp, url_prefix="/api/users")
app.register_blueprint(attendance_bp, url_prefix="/api/attendence")
app.register_blueprint(face_bp, url_prefix="/api/face")
app.register_blueprint(admin_bp, url_prefix="/api/admin")


@app.route("/", methods=["GET"])
@app.route("/health", methods=["GET"])
def health():
    return jsonify({"status": "ok"}), 200


try:
    init_db()
except Exception as e:
    print("DB init warning:", e)

start_background_warmup()

if __name__ == "__main__":
    port = int(os.environ.get("PORT", 5000))
    debug = os.environ.get("FLASK_DEBUG", "true").lower() == "true"
    app.run(host="0.0.0.0", port=port, debug=debug, use_reloader=False, threaded=True)
