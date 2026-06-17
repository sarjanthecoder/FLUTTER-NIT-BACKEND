import pytest
from fastapi.testclient import TestClient
import sys
import os

# Append parent directory of backend to sys.path
sys.path.append(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

from backend.main import app

client = TestClient(app)

def test_root_route():
    response = client.get("/")
    assert response.status_code == 200
    assert response.json() == {"status": "healthy", "message": "AI Agro Assistant API is running"}

def test_prices_endpoint_fallback():
    response = client.get("/prices?vegetable=Tomato&location=Coimbatore")
    assert response.status_code == 200
    data = response.json()
    assert "prices" in data
    assert len(data["prices"]) > 0
    assert data["prices"][0]["name"] == "Tomato"

def test_planner_endpoint_post():
    payload = {
        "land": "2",
        "unit": "Acres",
        "season": "Rabi",
        "soil": "Clay",
        "location": "Salem",
        "budget": "20000"
    }
    response = client.post("/planner", json=payload)
    assert response.status_code == 200
    data = response.json()
    assert "crops" in data
