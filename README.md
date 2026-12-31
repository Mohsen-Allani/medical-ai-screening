# Medical AI Screening

Two Flutter apps for doctors: one screens for megaloblastic anemia from a blood test, the other for diabetic retinopathy from eye photos. Both use a Flask server that a lab can host itself.

![A morning at a clinic: a doctor uses the two apps with two patients, then the lab approves a new doctor](docs/demo.webp)

The people are invented and the eyes are drawings. The results support a doctor and do not replace a medical diagnosis.

![Home screen, blood test result, eye photo analysis and prediction history](docs/apps.png)

## Background

I worked on this project during my summer 2025 internship at the Laboratory of Technology and Medical Imaging (LTIM-LR12ES06), Faculty of Medicine of Monastir, Tunisia.

The version I received was a single app for both diseases, with an admin website. Both kept their data in Firebase, and the models ran on Hugging Face. The lab wanted everything on its own servers, so I:

- wrote a Flask server with a MongoDB database that handles accounts, patients, visits and predictions
- moved the two models from Hugging Face to that server, so predictions run locally
- split the app in two, one for anemia and one for diabetic retinopathy
- moved the admin website to the same server, with a page that stores new training data there
- limited new doctors to five trial predictions until their account is approved

## What it does

- **Anemia app**: a random forest reads 26 values from the patient's file and blood test, typed by hand or imported from a CSV file ([example](docs/blood-test-example.csv)).
- **Retinopathy app**: a neural network (Inception) grades a photo of each eye from stage 0 (healthy) to stage 4.
- **Both apps**: patient records, visits, prediction history with filters, PDF reports, and a trash to restore deleted patients.
- **Admin website**: statistics, doctor approval, and upload of new training data. Training itself is not part of this repository.

## How it works

![A doctor's phone sends a blood test or an eye photo to the Flask server, which runs the model and returns the result. Saved results go to MongoDB](docs/how-it-works.webp)

The apps talk to the server over HTTP, with a token (JWT) that identifies the doctor. The same server code runs once for each app, with a separate database, model and port.

## Run the server

You need Python 3.10 to 3.13 and MongoDB.

```bash
cd backend
python -m venv .venv
source .venv/bin/activate    # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env
```

Fill in `.env`: a long random `JWT_SECRET_KEY`, and the email and password of the first administrator. Then start one server or both:

```bash
python run.py anemia        # port 5000
python run.py retinopathy   # port 7001
```

The retinopathy server also needs TensorFlow: `pip install -r requirements-retinopathy.txt`. Add `--port` if a port is already used.

The admin website is at `http://localhost:5000/admin/login` or `http://localhost:7001/admin/login`.

The trained models belong to the lab and are not included. The server expects them in `backend/models/`, as `random_forest_model.pkl` (anemia) and `model_retinopathy.hdf5` (retinopathy). Everything except the predictions works without them.

## Run the apps

You need Flutter 3.32 or newer.

```bash
cd apps/anemia              # or apps/retinopathy
flutter run --dart-define=SERVER_URL=http://localhost:5000
```

`SERVER_URL` is the address of the server, with port 7001 for retinopathy. An Android emulator reaches your computer at `10.0.2.2`; a real phone needs your computer's address on the network.

## Run the tests

The 30 tests cover accounts, patients, predictions and the admin website, with small stand-in models. They need MongoDB, where they create a temporary database and delete it at the end.

```bash
cd backend
pip install -r requirements-dev.txt
pytest
```

## Structure

```
backend/
  medical_api/     accounts, patients, predictions, admin website
  tests/
apps/
  anemia/          Flutter app for blood tests
  retinopathy/     Flutter app for eye photos
```

## Author

Mohsen Allani, for the Laboratory of Technology and Medical Imaging (LTIM).
