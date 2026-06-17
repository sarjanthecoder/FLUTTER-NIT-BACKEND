from fastapi import APIRouter, HTTPException, Query
from typing import Optional
from backend.services import weather_service

router = APIRouter()

@router.get("/weather")
async def get_weather(
    lat: Optional[float] = Query(None),
    lon: Optional[float] = Query(None),
    city: Optional[str] = Query(None)
):
    try:
        data = await weather_service.get_weather_data(city=city, lat=lat, lon=lon)
        return data
    except ValueError as ve:
        raise HTTPException(status_code=400, detail=str(ve))
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch weather: {str(e)}")

@router.get("/weather-history")
async def get_weather_history(
    lat: float = Query(...),
    lon: float = Query(...)
):
    try:
        history = await weather_service.get_historical_weather(lat=lat, lon=lon)
        return {"history": history}
    except ValueError as ve:
        raise HTTPException(status_code=400, detail=str(ve))
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch weather history: {str(e)}")
