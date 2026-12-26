"""Flask API shared by the anemia and retinopathy mobile apps."""

from flask import Flask, jsonify
from flask_cors import CORS
from flask_jwt_extended import JWTManager
from werkzeug.exceptions import HTTPException

from . import admin, auth, database, patients, predictions
from .config import build_config
from .predictors import create_predictor


def create_app(app_name, overrides=None):
    """Build the API for one app: its database, its model and its routes."""
    app = Flask(__name__, static_folder=None)
    app.config.update(build_config(app_name))
    app.config.update(overrides or {})

    CORS(app, origins=app.config["CORS_ORIGINS"])
    JWTManager(app)
    database.connect(app)
    auth.create_default_admin(app)
    app.extensions["predictor"] = create_predictor(app_name, app.config["MODEL_PATH"])

    for module in (auth, patients, predictions, admin):
        app.register_blueprint(module.bp)

    @app.get("/health")
    def health():
        return jsonify(
            status="healthy",
            app=app_name,
            model_available=app.extensions["predictor"].is_available(),
        )

    @app.errorhandler(HTTPException)
    def http_error(error):
        return jsonify(error=error.description), error.code

    @app.errorhandler(Exception)
    def unexpected_error(error):
        app.logger.exception("Unexpected error")
        return jsonify(error="Internal server error"), 500

    return app
