"""Start the API for one of the two apps: python run.py anemia | retinopathy"""

import argparse

from dotenv import load_dotenv

from medical_api import create_app
from medical_api.config import APPS

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("app", choices=sorted(APPS))
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, help="default: 5000 for anemia, 7001 for retinopathy")
    args = parser.parse_args()

    load_dotenv()
    app = create_app(args.app)
    app.run(host=args.host, port=args.port or APPS[args.app]["port"])
