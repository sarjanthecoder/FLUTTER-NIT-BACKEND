from fastapi import APIRouter, HTTPException
from backend.services import news_service

router = APIRouter()

@router.get("/agri-news")
async def get_agri_news():
    try:
        articles = await news_service.fetch_agri_news()
        return articles
    except ValueError as ve:
        raise HTTPException(status_code=500, detail=str(ve))
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch news: {str(e)}")
