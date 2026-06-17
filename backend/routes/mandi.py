from fastapi import APIRouter, HTTPException, Query
from backend.services import mandi_service

router = APIRouter()

@router.get("/prices")
async def get_prices(
    vegetable: str = Query(...),
    location: str = Query(...)
):
    if not vegetable.strip() or not location.strip():
        raise HTTPException(status_code=400, detail="Vegetable and location parameters are required.")
    
    try:
        prices_result = await mandi_service.fetch_commodity_price(vegetable, location)
        return prices_result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/vegetable-info")
async def get_vegetable_info(
    name: str = Query(...)
):
    if not name.strip():
        raise HTTPException(status_code=400, detail="Vegetable name is required.")
        
    try:
        veg_info = await mandi_service.fetch_vegetable_info(name)
        return veg_info
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
