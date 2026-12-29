# Medical AI Screening

Two Flutter apps that help doctors screen for anemia from blood values and for diabetic retinopathy from eye photos, with one Flask server that a lab can host itself.

![Demo of the two apps and the admin website](docs/demo.webp)

![Home screen, blood test result, eye photo analysis and patient list](docs/apps.png)

![The admin dashboard](docs/admin-dashboard.png)

The demo and the pictures use invented patients, a drawn eye and placeholder results, so they say nothing about the accuracy of the models. These apps are a research prototype and do not replace a medical diagnosis.

## Background

I worked on this project during my summer 2025 internship at the Laboratory of Technology and Medical Imaging (LTIM-LR12ES06), Faculty of Medicine of Monastir, Tunisia.

The version I received was a single app for both diseases, with an admin website. Both kept their data in Firebase, and the models ran on Hugging Face. The lab wanted everything on its own servers, so I:

- wrote a Flask server with a MongoDB database that handles accounts, patients, visits and predictions, and runs the models itself
- split the app in two, one for anemia and one for diabetic retinopathy
- moved the admin website to the same server, with a page that stores new training data there
- limited new doctors to five trial predictions until their account is approved

## What it does

- **Anemia app**: a random forest reads 26 blood values, typed by hand or imported from a CSV file.
- **Retinopathy app**: an Inception network grades a photo of each eye from stage 0 (healthy) to stage 4.
- **Both apps**: patient records, visits, prediction history with filters, PDF reports, and a trash to restore deleted patients.
- **Doctor accounts**: a new doctor gets 5 free trials, then an administrator must approve the account.
- **Admin website**: statistics, doctor approval, and upload of new training data. Training itself is not part of this repository.

## How it works

![A doctor's phone sends blood values or an eye photo to the Flask server, which runs the model and returns the result. Saved results go to MongoDB](docs/how-it-works.webp)

The apps talk to the server over HTTP, with a token (JWT) that identifies the doctor. The same server code runs once for each app, with a separate database, model and port.

## Run the server

You need Python 3 and MongoDB.

```bash
cd backend
pip install -r requirements.txt
cp .env.example .env
```

Fill in `.env`: a long random `JWT_SECRET_KEY`, and the email and password of the first administrator. Then start one server or both:

```bash
python run.py anemia        # port 5000
python run.py retinopathy   # port 7001, also needs requirements-retinopathy.txt
```

The admin website is at `http://localhost:5000/admin/login` or `http://localhost:7001/admin/login`.

The trained models are not included. Without them everything works except the predictions. To enable these, put `random_forest_model.pkl` (anemia) and `model_retinopathy.hdf5` (retinopathy) in `backend/models/`.

## Run the apps

You need Flutter 3.32 or newer.

```bash
cd apps/anemia              # or apps/retinopathy
flutter run --dart-define=SERVER_URL=http://localhost:5000
```

`SERVER_URL` is the address of the server, with port 7001 for retinopathy. An Android emulator reaches your computer at `10.0.2.2`; a real phone needs its address on your network.

## Run the tests

The tests need MongoDB. They create a temporary database and delete it at the end.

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
  anemia/          Flutter app for blood values
  retinopathy/     Flutter app for eye photos
```

## Author

Mohsen Allani, for the Laboratory of Technology and Medical Imaging.
