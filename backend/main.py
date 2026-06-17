from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from backend.firebase.connection import initialize_firebase
from backend.routes import ai, weather, mandi, marketplace, payments, news

app = FastAPI(
    title="AI Agro Assistant API",
    description="FastAPI Backend for AgriTech Startup mobile and web platforms",
    version="1.0.0"
)

# CORS Configuration
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Startup Event
@app.on_event("startup")
async def startup_event():
    print("FastAPI Backend starting up...")
    initialize_firebase()

# Root Endpoint for Health Check
@app.get("/")
async def root():
    return {"status": "healthy", "message": "AI Agro Assistant API is running"}

# Register Routers (No prefixes to match Flask exact paths)
app.include_router(ai.router)
app.include_router(weather.router)
app.include_router(mandi.router)
app.include_router(marketplace.router)
app.include_router(payments.router)
app.include_router(news.router)

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=5000, reload=True)
