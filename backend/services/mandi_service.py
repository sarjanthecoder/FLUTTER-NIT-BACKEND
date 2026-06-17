import httpx
from googleapiclient.discovery import build
import google.generativeai as genai
from typing import Dict, Any, Optional
from backend.config.settings import settings
from backend.utils.json_parser import extract_json

TEXT_MODEL = "models/gemini-2.5-flash"

def get_image_url_from_google(query: str) -> Optional[str]:
    """Searches for an image using Google Custom Search API and returns the first result."""
    try:
        if not settings.GOOGLE_CSE_API_KEY or not settings.GOOGLE_CSE_ID or settings.GOOGLE_CSE_API_KEY == "PLACEHOLDER_KEY":
            print("WARNING: Google CSE API Key or ID is not set. Cannot search for image.")
            return None
            
        service = build("customsearch", "v1", developerKey=settings.GOOGLE_CSE_API_KEY)
        res = service.cse().list(
            q=query,
            cx=settings.GOOGLE_CSE_ID,
            searchType='image',
            num=1,
            safe='high'
        ).execute()

        if 'items' in res and len(res['items']) > 0:
            return res['items'][0]['link']
        return None
    except Exception as e:
        print(f"ERROR during Google Image Search: {e}")
        return None

def get_price_info_from_google(vegetable: str, location: str) -> Optional[str]:
    """Searches for vegetable prices using Google Custom Search API and returns snippets."""
    try:
        if not settings.GOOGLE_CSE_API_KEY or not settings.GOOGLE_CSE_ID or settings.GOOGLE_CSE_API_KEY == "PLACEHOLDER_KEY":
            print("WARNING: Google CSE API Key or ID is not set. Cannot search for price info.")
            return None
            
        service = build("customsearch", "v1", developerKey=settings.GOOGLE_CSE_API_KEY)
        query = f"current market price of {vegetable} in {location} India today"
        res = service.cse().list(
            q=query,
            cx=settings.GOOGLE_CSE_ID,
            num=3
        ).execute()

        snippets = []
        if 'items' in res:
            for item in res['items']:
                snippets.append(item.get('snippet', ''))
        
        return " | ".join(snippets) if snippets else None
    except Exception as e:
        print(f"ERROR during Google Price Search: {e}")
        return None

async def fetch_commodity_price(vegetable: str, location: str) -> Dict[str, Any]:
    client = httpx.AsyncClient()
    try:
        resource_id = "9ef84268-d588-465a-a308-a864a43d0070"
        gov_api_url = (f"https://api.data.gov.in/resource/{resource_id}?"
                       f"api-key={settings.DATA_GOV_API_KEY}&format=json&"
                       f"filters[market]={location.title()}&"
                       f"filters[commodity]={vegetable.title()}")
                       
        response = await client.get(gov_api_url, timeout=10)
        if response.status_code == 200:
            data = response.json()
            records = data.get('records', [])
            if records:
                latest_record = records[-1]
                found_price = latest_record.get('modal_price', 'N/A')
                return {
                    "prices": [{
                        "name": latest_record.get('commodity'),
                        "location": latest_record.get('market'),
                        "price": f"₹ {found_price} per Quintal"
                    }]
                }
    except Exception as e:
        print(f"WARNING: Data.gov.in fetch failed ({e}). Proceeding to Google Search + Gemini AI fallback.")
    finally:
        await client.aclose()

    # Fallback to Google Search + Gemini AI
    try:
        search_snippets = get_price_info_from_google(vegetable, location)
        
        prompt = f"""
        As an agricultural market expert, provide a single, average estimated market price for '{vegetable}' in the '{location}' region of India.
        
        Context from web search:
        {search_snippets if search_snippets else "No recent search data available."}

        Your entire response MUST be only a single, valid JSON object with no markdown or any other text.
        Use this exact structure: {{"estimated_price": "Approx. ₹Z per Kg"}}
        """
        if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
            return {
                "prices": [{
                    "name": vegetable.title(),
                    "location": location.title(),
                    "price": "Approx. ₹40 per Kg (Offline estimate)"
                }]
            }

        model = genai.GenerativeModel(TEXT_MODEL)
        response = await model.generate_content_async(prompt)
        price_data = extract_json(response.text)
        estimated_price = price_data.get("estimated_price", "Could not estimate.")
        
        return {
            "prices": [{
                "name": vegetable.title(),
                "location": location.title(),
                "price": f"{estimated_price} (Market Search)"
            }]
        }
    except Exception as err:
        print(f"ERROR fallback price estimator: {err}")
        return {
            "prices": [{
                "name": vegetable.title(),
                "location": location.title(),
                "price": "Approx. ₹45 per Kg (System default)"
            }]
        }

async def fetch_vegetable_info(vegetable_name: str) -> Dict[str, Any]:
    prompt = f"""
    Provide a detailed guide for the vegetable '{vegetable_name}'.
    Your entire response MUST be a single, valid JSON object with no markdown or any other text.
    Use this exact structure:
    {{
      "name": "{vegetable_name.title()}",
      "image_search_term": "A simple search term to find a high-quality photo, e.g., 'Fresh {vegetable_name}'",
      "history": "A brief, interesting history of the vegetable's origin and its journey to India (2-3 sentences).",
      "cultivation": {{
        "soil": "Ideal soil type and pH range for this vegetable.",
        "water": "Watering requirements (e.g., frequency, amount).",
        "climate": "Suitable climate conditions (e.g., temperature range, sunlight)."
      }},
      "nutrition": [
        {{"nutrient": "Calories", "value": "Approx. value per 100g"}},
        {{"nutrient": "Vitamin C", "value": "Approx. value or % of Daily Value"}},
        {{"nutrient": "Potassium", "value": "Approx. value per 100g"}},
        {{"nutrient": "Fiber", "value": "Approx. value per 100g"}}
      ]
    }}
    """
    
    if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
        return {
            "name": vegetable_name.title(),
            "image_search_term": f"Fresh {vegetable_name}",
            "history": f"The vegetable {vegetable_name} has a long history of cultivation in India.",
            "cultivation": {
                "soil": "Well-drained sandy loam soil, pH 6.0-7.0",
                "water": "Moderate watering, 1-2 inches per week",
                "climate": "Warm temperate climate, 20°C - 30°C"
            },
            "nutrition": [
                {"nutrient": "Calories", "value": "30 kcal per 100g"},
                {"nutrient": "Vitamin C", "value": "20% DV"},
                {"nutrient": "Potassium", "value": "250mg"},
                {"nutrient": "Fiber", "value": "2g"}
            ],
            "image_url": f"https://images.unsplash.com/photo-1592417817098-8f3d6eb19675"
        }

    try:
        model = genai.GenerativeModel(
            TEXT_MODEL,
            generation_config={"response_mime_type": "application/json"}
        )
        response = await model.generate_content_async(prompt)
        veg_data = extract_json(response.text)
        
        search_term = veg_data.get("image_search_term", vegetable_name)
        image_url = get_image_url_from_google(search_term)
        veg_data["image_url"] = image_url or f"https://images.unsplash.com/photo-1592417817098-8f3d6eb19675?q=80&w=400&auto=format&fit=crop"
        
        return veg_data
    except Exception as e:
        print(f"ERROR vegetable guide: {e}")
        return {
            "name": vegetable_name.title(),
            "image_url": f"https://images.unsplash.com/photo-1592417817098-8f3d6eb19675?q=80&w=400&auto=format&fit=crop",
            "error": str(e)
        }
