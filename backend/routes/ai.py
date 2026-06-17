from fastapi import APIRouter, Request, Form, UploadFile, File, HTTPException
from typing import Optional
from backend.models.schemas import (
    ChatbotRequest, VoiceIntelligenceRequest, ExplainResultsRequest,
    TranslateReportRequest, LeafFollowupRequest, WeatherIntelligenceRequest,
    CultivationPlannerRequest
)
from backend.services import gemini_service
from datetime import datetime

router = APIRouter()

@router.post("/ask-agro-assistant")
async def ask_agro_assistant(req: ChatbotRequest):
    answer = await gemini_service.generate_chatbot_answer(req.question)
    return {"answer": answer}

@router.post("/voice-intelligence")
async def voice_intelligence(req: VoiceIntelligenceRequest):
    result = await gemini_service.parse_voice_intelligence(req.transcript)
    return result

@router.post("/explain-results")
async def explain_results(req: ExplainResultsRequest):
    explanation = await gemini_service.generate_explanation(req.type, req.data)
    return {"explanation": explanation}

@router.post("/predict")
async def predict(
    leaf: UploadFile = File(...),
    source: str = Form("upload"),
    brief: str = Form("false")
):
    try:
        file_bytes = await leaf.read()
        is_brief_bool = brief.lower() == "true"
        report_text = await gemini_service.predict_leaf_disease(file_bytes, source, is_brief_bool)
        return {"prediction_text": report_text}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Leaf prediction error: {str(e)}")

@router.post("/translate-report")
async def translate_report(req: TranslateReportRequest):
    translated = await gemini_service.translate_disease_report(req.text, req.language)
    return {"translated_text": translated}

@router.post("/ask-leaf-followup")
async def ask_leaf_followup(req: LeafFollowupRequest):
    answer = await gemini_service.ask_leaf_followup_chat(req.question, req.report)
    return {"answer": answer}

@router.api_route("/weather-intelligence", methods=["GET", "POST"])
async def weather_intelligence(
    request: Request,
    city: Optional[str] = "Coimbatore"
):
    weather_info = {}
    
    if request.method == "POST":
        try:
            data = await request.json()
            weather_info = data.get("weather", {})
            city = data.get("city", "Unknown Location")
        except Exception:
            raise HTTPException(status_code=400, detail="Invalid JSON body")
    
    result = await gemini_service.generate_weather_intelligence(city, weather_info)
    return result

def get_current_indian_season() -> str:
    current_month = datetime.now().month
    if 6 <= current_month <= 10:
        return "Kharif (Monsoon Crop)"
    elif 11 <= current_month or current_month <= 3:
        return "Rabi (Winter Crop)"
    else:
        return "Zaid (Summer Crop)"

@router.api_route("/planner", methods=["GET", "POST"])
async def planner(
    request: Request,
    crop: Optional[str] = None,
    area: Optional[str] = None,
    location: Optional[str] = None
):
    if request.method == "POST":
        try:
            data = await request.json()
            land = str(data.get("land", "1")).strip()
            unit = str(data.get("unit", "Acres")).strip()
            season = str(data.get("season", "Kharif")).strip()
            soil = str(data.get("soil", "General Red soil")).strip()
            loc = str(data.get("location", "Coimbatore")).strip()
            budget = str(data.get("budget", "")).strip()
        except Exception:
            raise HTTPException(status_code=400, detail="Invalid JSON body")
            
        result = await gemini_service.generate_cultivation_plan(land, unit, season, soil, loc, budget)
        return result
    else:
        # GET request handling
        if not crop or not area or not location:
            raise HTTPException(status_code=400, detail="Crop, area, and location parameters are required for GET")
        current_season = get_current_indian_season()
        result = await gemini_service.generate_specific_crop_schedule(crop, area, location, current_season)
        return result
