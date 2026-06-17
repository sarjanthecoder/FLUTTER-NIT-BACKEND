import os
import firebase_admin
from firebase_admin import credentials, firestore
from backend.config.settings import settings

db = None

def initialize_firebase():
    global db
    try:
        cred_path = settings.FIREBASE_CREDENTIALS_PATH
        if not os.path.exists(cred_path):
            # Fallback to local in workspace/backend folder
            local_path = os.path.join(os.path.dirname(os.path.dirname(__file__)), "serviceAccountKey.json")
            if os.path.exists("serviceAccountKey.json"):
                cred_path = "serviceAccountKey.json"
            elif os.path.exists(local_path):
                cred_path = local_path
            else:
                print(f"WARNING: Firebase credentials not found at '{cred_path}' or local directories. Firestore operations will fail.")
                return None
        
        if not firebase_admin._apps:
            cred = credentials.Certificate(cred_path)
            firebase_admin.initialize_app(cred)
            print("Firebase Admin SDK initialized successfully.")
        
        db = firestore.client()
        print("Firestore client initialized successfully.")
        return db
    except Exception as e:
        print(f"ERROR initializing Firebase Admin SDK: {e}")
        return None

def get_db():
    global db
    if db is None:
        db = initialize_firebase()
    return db
