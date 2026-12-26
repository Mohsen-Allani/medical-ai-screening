"""Settings of the two apps. Secrets come from the environment, never from the code."""

import os
from datetime import timedelta
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parent.parent

APPS = {
    "anemia": {
        "port": 5000,
        "database": "anemia_db",
        "model": "random_forest_model.pkl",
    },
    "retinopathy": {
        "port": 7001,
        "database": "retinopathy_db",
        "model": "model_retinopathy.hdf5",
    },
}


def build_config(app_name):
    settings = APPS[app_name]
    return {
        "APP_NAME": app_name,
        "JWT_SECRET_KEY": os.getenv("JWT_SECRET_KEY"),
        "JWT_ACCESS_TOKEN_EXPIRES": timedelta(hours=12),
        "MONGODB_URI": os.getenv("MONGODB_URI", "mongodb://localhost:27017/"),
        "MONGODB_DATABASE": settings["database"],
        "ADMIN_EMAIL": os.getenv("ADMIN_EMAIL"),
        "ADMIN_PASSWORD": os.getenv("ADMIN_PASSWORD"),
        "CORS_ORIGINS": os.getenv("CORS_ORIGINS", "*").split(","),
        "MODEL_PATH": BACKEND_DIR / "models" / settings["model"],
        "UPLOAD_FOLDER": BACKEND_DIR / "uploads" / app_name,
        "MAX_CONTENT_LENGTH": 20 * 1024 * 1024,
    }
