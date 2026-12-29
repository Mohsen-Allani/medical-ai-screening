"""The two models. They load on first use, so the API also runs without them."""

import io
import os
import pickle

LABELS = {0: "Not megaloblastic", 1: "Megaloblastic"}


class ModelUnavailable(Exception):
    """The model file is missing on this server."""


class Predictor:
    def __init__(self, path):
        self.path = path
        self._model = None

    def is_available(self):
        return self._model is not None or self.path.exists()

    @property
    def model(self):
        if self._model is None:
            if not self.path.exists():
                raise ModelUnavailable(f"{self.path.name} is not installed on the server")
            self._model = self.load()
        return self._model


class AnemiaPredictor(Predictor):
    """Random forest that looks for megaloblastic anemia in 26 values sent as a CSV file."""

    def load(self):
        with open(self.path, "rb") as file:
            return pickle.load(file)

    def predict(self, csv_bytes):
        import pandas as pd

        rows = pd.read_csv(io.BytesIO(csv_bytes))
        if rows.empty:
            raise ValueError("The CSV file has no data row")

        columns = list(getattr(self.model, "feature_names_in_", rows.columns))
        missing = [name for name in columns if name not in rows.columns]
        if missing:
            raise ValueError(f"Missing columns: {', '.join(missing)}")
        rows = rows[columns].apply(pd.to_numeric, errors="coerce")
        incomplete = rows.columns[rows.isna().any()]
        if len(incomplete):
            raise ValueError(f"Missing or invalid values: {', '.join(incomplete)}")

        predictions = self.model.predict(rows)
        probabilities = self.model.predict_proba(rows).max(axis=1)
        return [
            {"prediction": LABELS.get(int(value), str(value)), "probability": float(probability)}
            for value, probability in zip(predictions, probabilities)
        ]


class RetinopathyPredictor(Predictor):
    """Inception network that grades an eye fundus photo from stage 0 to stage 4."""

    IMAGE_SIZE = (299, 299)

    def load(self):
        # On some processors oneDNN makes a prediction take minutes instead of a second.
        os.environ.setdefault("TF_ENABLE_ONEDNN_OPTS", "0")
        import tensorflow as tf

        return tf.keras.models.load_model(self.path, compile=False)

    def predict(self, image_bytes):
        import numpy as np
        from PIL import Image, UnidentifiedImageError

        try:
            image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        except UnidentifiedImageError as error:
            raise ValueError("This file is not a valid image") from error

        pixels = np.asarray(image.resize(self.IMAGE_SIZE), dtype=np.float32) / 255.0
        scores = self.model.predict(pixels[np.newaxis])[0]
        stage = int(np.argmax(scores))
        return {
            "stage": stage,
            "confidence": float(scores[stage]),
            "description": f"Stage {stage} retinopathy" if stage else "No retinopathy",
        }


def create_predictor(app_name, path):
    return {"anemia": AnemiaPredictor, "retinopathy": RetinopathyPredictor}[app_name](path)
