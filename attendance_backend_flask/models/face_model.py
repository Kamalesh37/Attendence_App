import numpy as np
from deepface import DeepFace
from numpy.linalg import norm
import tempfile, os

def extract_embedding(image_bytes):
    with tempfile.NamedTemporaryFile(delete=False, suffix=".jpg") as f:
        f.write(image_bytes)
        path = f.name

    try:
        reps = DeepFace.represent(
            img_path=path,
            model_name="Facenet512",
            detector_backend="retinaface",
            enforce_detection=True
        )
        emb = np.array(reps[0]["embedding"], dtype="float32")
        emb = emb / norm(emb)
        return emb
    except Exception as e:
        print("DeepFace error:", e)
        return None
    finally:
        os.remove(path)

def verify_faces(e1, e2, threshold=0.70):
    similarity = float(np.dot(e1, e2))
    return similarity >= threshold, similarity
