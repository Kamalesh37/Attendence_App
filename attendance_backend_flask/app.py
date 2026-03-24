from flask import Flask
from flask_cors import CORS
from routes.users import users_bp
from routes.attendance import attendance_bp
from routes.admin import admin_bp
from routes.face import face_bp

app = Flask(__name__)
app.url_map.strict_slashes = False

CORS(app, supports_credentials=True, origins="*")

app.register_blueprint(users_bp, url_prefix="/api/users")
app.register_blueprint(attendance_bp, url_prefix="/api/attendence")
app.register_blueprint(face_bp, url_prefix="/api/face")
app.register_blueprint(admin_bp, url_prefix="/api/admin")

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
