import os
import threading
import urllib.request

import cv2
import numpy as np
from numpy.linalg import norm

MAX_IMAGE_DIM = 640
FACE_MATCH_THRESHOLD = float(os.environ.get("FACE_MATCH_THRESHOLD", 0.363))

_ML_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "ml")
_YUNET_PATH = os.path.join(_ML_DIR, "face_detection_yunet_2023mar.onnx")
_SFACE_PATH = os.path.join(_ML_DIR, "face_recognition_sface_2021dec.onnx")

_YUNET_URL = (
    "https://github.com/opencv/opencv_zoo/raw/main/models/"
    "face_detection_yunet/face_detection_yunet_2023mar.onnx"
)
_SFACE_URL = (
    "https://github.com/opencv/opencv_zoo/raw/main/models/"
    "face_recognition_sface/face_recognition_sface_2021dec.onnx"
)

_warmup_lock = threading.Lock()
_infer_lock = threading.Lock()
_detector = None
_recognizer = None


def ensure_weights():
    """Download YuNet and SFace ONNX weights into ml/ if not already present."""
    os.makedirs(_ML_DIR, exist_ok=True)
    for path, url in ((_YUNET_PATH, _YUNET_URL), (_SFACE_PATH, _SFACE_URL)):
        if not os.path.exists(path):
            tmp_path = f"{path}.tmp"
            urllib.request.urlretrieve(url, tmp_path)
            os.replace(tmp_path, path)


def warmup_models():
    """Load YuNet detector and SFace recognizer once (thread-safe)."""
    global _detector, _recognizer
    if _detector is not None and _recognizer is not None:
        return
    with _warmup_lock:
        if _detector is not None and _recognizer is not None:
            return
        ensure_weights()
        _detector = cv2.FaceDetectorYN.create(
            _YUNET_PATH, "", (MAX_IMAGE_DIM, MAX_IMAGE_DIM), 0.7, 0.3, 5000
        )
        _recognizer = cv2.FaceRecognizerSF.create(_SFACE_PATH, "")


def start_background_warmup():
    """Warm up models in a daemon thread so Gunicorn/Render binds $PORT immediately."""
    t = threading.Thread(target=_safe_warmup, daemon=True)
    t.start()


def _safe_warmup():
    try:
        warmup_models()
    except Exception as e:
        print("Model warmup warning:", e)


def _decode_and_resize(image_bytes):
    buf = np.frombuffer(image_bytes, dtype=np.uint8)
    img = cv2.imdecode(buf, cv2.IMREAD_COLOR)
    if img is None:
        return None

    h, w = img.shape[:2]
    max_dim = max(h, w)
    if max_dim > MAX_IMAGE_DIM:
        scale = MAX_IMAGE_DIM / float(max_dim)
        img = cv2.resize(
            img,
            (int(w * scale), int(h * scale)),
            interpolation=cv2.INTER_AREA,
        )
    return img


def extract_embedding(image_bytes):
    img = _decode_and_resize(image_bytes)
    if img is None:
        return None

    warmup_models()

    try:
        h, w = img.shape[:2]
        with _infer_lock:
            _detector.setInputSize((w, h))
            _, faces = _detector.detect(img)
            if faces is None or len(faces) == 0:
                return None

            # Select the largest detected face to ignore background faces
            best_face = max(faces, key=lambda f: float(f[2] * f[3]))
            aligned = _recognizer.alignCrop(img, best_face)
            feat = _recognizer.feature(aligned)

        emb = np.asarray(feat[0], dtype="float32")
        n = norm(emb)
        if n == 0:
            return None
        return emb / n
    except Exception as e:
        print("Face model error:", e)
        return None


def verify_faces(e1, e2, threshold=FACE_MATCH_THRESHOLD):
    similarity = float(np.dot(e1, e2))
    return similarity >= threshold, similarity
