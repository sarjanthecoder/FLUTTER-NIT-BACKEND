import httpx
from typing import Dict, Any
from backend.config.settings import settings

async def fetch_agri_news() -> Dict[str, Any]:
    if not settings.NEWS_API_KEY:
        raise ValueError("News API key is not configured.")

    search_query = ('("agriculture" AND "india") OR '
                    '("farming" AND "india") OR '
                    '("indian farmers") OR '
                    '("crops price" AND "india") OR '
                    '("horticulture" AND "india") OR '
                    '("monsoon" AND "crops") OR '
                    '("fertilizer policy" AND "india")')

    url = (f"https://newsapi.org/v2/everything?"
           f"q={search_query}"
           f"&language=en"
           f"&sortBy=publishedAt"
           f"&apiKey={settings.NEWS_API_KEY}")

    client = httpx.AsyncClient()
    try:
        response = await client.get(url, timeout=10)
        response.raise_for_status()
        news_data = response.json()
        filtered_articles = [article for article in news_data.get("articles", []) if article.get("title") != "[Removed]"]
        return {"articles": filtered_articles[:20]}
    finally:
        await client.aclose()
