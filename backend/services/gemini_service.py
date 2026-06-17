import json
import base64
import google.generativeai as genai
from backend.config.settings import settings
from backend.utils.json_parser import extract_json

TEXT_MODEL = "models/gemini-2.5-flash"
VISION_MODEL = "models/gemini-2.5-flash"

# Configure gemini once
if settings.GEMINI_API_KEY and not settings.GEMINI_API_KEY.startswith("your_"):
    genai.configure(api_key=settings.GEMINI_API_KEY)

async def generate_chatbot_answer(user_question: str) -> str:
    system_prompt = """
    You are 'Agro Assistant', a friendly and helpful AI chatbot for a web application designed for farmers.
    Your purpose is to answer user questions about the features of the Agro Assistant application.
    Your answers should be concise, helpful, and in a conversational tone.

    Here is a summary of the application's features:
    - *Crop Disease Prediction*: Users can upload an image of a crop leaf, and the AI will identify if it has a disease and suggest remedies.
    - *Weather Forecast*: Provides real-time weather updates for any city or the user's current location. It also shows weather in nearby major cities.
    - *Market Prices*: Tracks the latest prices of vegetables in local markets like Coimbatore and Salem.
    - *AI Planner*: Gives intelligent suggestions for crops to plant based on land area and season (Kharif, Rabi, Summer). It provides estimated costs and farming tips.
    - *Buy/Sell Marketplace*: A platform where farmers can list their products (vegetables, fruits, grains) for sale, and buyers can browse and purchase them.
    - *Agri News*: Shows the latest agricultural news from India and around the world.
    - *Agri Loan Application*: A step-by-step form that allows farmers to apply for loans by uploading PAN Card, bank statement, and personal details. After checking eligibility, users can submit a final application. The interest rate is 1% per annum with monthly repayment terms.
    - *About Us*: Information about the app's mission and the development team (Lokesh, Sarjan, Nishanth, Karthick). Our Mentors ...Dr.P.Thangavelu (Principal) and Dr.R.Senthil Kumar (HOD)

    Based on this information, please answer the user's question. If the question is unrelated to the Agro Assistant application or its features, politely state that you can only answer questions about the application.
    """
    if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
        return "(Offline Mode) Agro Assistant here! Please configure your Gemini API Key in the settings to chat in real-time."
    
    try:
        model = genai.GenerativeModel(TEXT_MODEL)
        response = await model.generate_content_async(
            f"System Prompt: {system_prompt}\n\nUser Question: {user_question}"
        )
        return response.text
    except Exception as e:
        print(f"ERROR chatbot assistant: {e}")
        return f"I'm sorry, I encountered an issue: {e}"

async def parse_voice_intelligence(transcript: str) -> dict:
    # Local Regex Fallback for common actions
    def get_fallback_intent(txt):
        txt = txt.lower()
        if any(k in txt for k in ["weather", "வானிலை", "மழை", "forecast"]):
            city_match = txt.split("in")[-1].strip() if "in" in txt else ""
            return {"type": "command", "action": "weather", "params": {"city": city_match}, "answer": "Opening weather...", "speech": "Sure, let me check the weather."}
        if any(k in txt for k in ["price", "விலை", "market", "market prices"]):
            return {"type": "command", "action": "price", "answer": "Checking market prices...", "speech": "Sure, checking the latest commodity prices."}
        if any(k in txt for k in ["planner", "திட்டம்", "plan", "guide"]):
            return {"type": "command", "action": "planner", "answer": "Opening AI Planner...", "speech": "Switching to the farming planner."}
        if any(k in txt for k in ["scan", "disease", "நோய்", "leaf"]):
            return {"type": "command", "action": "disease", "answer": "Opening leaf scanner...", "speech": "Ready to scan for crop diseases."}
        if any(k in txt for k in ["sell", "buy", "marketplace", "market"]):
            return {"type": "command", "action": "buysell", "answer": "Opening marketplace...", "speech": "Taking you to the buy and sell section."}
        return None

    fallback = get_fallback_intent(transcript)
    system_prompt = """
    You are the 'Agro Intelligence' engine. Your job is to parse the user's voice transcript (which could be in English or Tamil) and determine if it's a 'command' to navigate the app or a 'question' to be answered.

    **App Commands:**
    - weather: Show weather results. Requires 'city'.
    - disease: Navigate to Crop Guide (scan leaf).
    - price: Navigate to Market Prices. Requires 'vegetable' and 'location'.
    - planner: Navigate to AI Planner.
    - news: Navigate to Agri News.
    - loan: Navigate to Agri Loan.

    **Response Format:**
    Your response must be a single block of JSON.
    {
        "type": "command" or "answer",
        "action": "weather", "disease", "price", "planner", "news", or "loan" (only if type is command),
        "params": {"city": "...", "vegetable": "...", "location": "..."} (only if command needs them),
        "answer": "Your concise AI response here" (if type is answer or if you want to 'speak' back the action),
        "speech": "A natural sounding sentence to be spoken via TTS"
    }

    **Tamil Keywords Examples:**
    - 'வானிலை' (Vannilai - Weather)
    - 'மழை' (Mazhai - Rain/Weather)
    - 'விலை' (Vilai - Price)
    - 'திட்டம்' (Thittam - Planner)
    - 'நோய்' (Noi - Disease)
    """

    if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
        if fallback:
            return fallback
        return {"type": "answer", "answer": "AI voice engine offline (Gemini key missing).", "speech": "Please configure your Gemini API Key."}

    try:
        model = genai.GenerativeModel(TEXT_MODEL)
        response = await model.generate_content_async(
            f"System Prompt: {system_prompt}\n\nUser Transcript: {transcript}"
        )
        return extract_json(response.text)
    except Exception as e:
        print(f"ERROR voice intelligence: {e}")
        if fallback:
            fallback["answer"] = "(Safe Mode) " + fallback["answer"]
            return fallback
        return {"type": "answer", "answer": "Voice intelligence engine currently unavailable.", "speech": "I couldn't process that voice request."}

async def generate_explanation(context_type: str, raw_data: dict) -> str:
    system_prompt = f"""
    You are the 'Agro Speaker'. Your task is to provide a friendly, detailed spoken summary of the provided {context_type} data.
    If the data is in English, you can summarize in English but keep it natural. 
    If the user context (Tamil) is detected, provide the explanation in Tamil (Tanglish or pure Tamil is fine, but make it very clear for a farmer).
    The goal is to explain the most important details (e.g., temperature, rain chances, or market prices) out loud.
    """
    if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
        return f"Here is the {context_type} information. (Detailed speech summary is offline)"

    try:
        model = genai.GenerativeModel(TEXT_MODEL)
        response = await model.generate_content_async(
            f"System Prompt: {system_prompt}\n\nRaw Data: {json.dumps(raw_data)}"
        )
        return response.text
    except Exception as e:
        print(f"ERROR explanation: {e}")
        return f"I have fetched the {context_type} details. Please check your screen."

async def predict_leaf_disease(file_bytes: bytes, source: str = "upload", is_brief: bool = False) -> str:
    prompt_text = f"""
    You are an advanced AI Crop Disease Prediction Engine.
    Analyze the provided leaf image and generate a structured, farmer-friendly diagnosis report.
    
    { "SOURCE: Analyzed using live camera image" if source == "camera" else "" }
    
    GENERAL RULES:
    - Output must be clean, readable plain text.
    - NO JSON, no markdown symbols (no asterisks, no hashes, no backticks).
    - Use simple, professional, and practical language.
    - Default language is English.
    - Be short, sweet, and confident.
    - End with: "This problem is common and controllable. Timely action will protect your crop."

    { "MODE: BRIEF MODE. Show ONLY: Disease Name, Severity, What to Do Today, Medicine Name." if is_brief else "MODE: FULL ANALYSIS" }

    OUTPUT STRUCTURE (Use these exact headings in order):

    CROP IDENTIFICATION
    - Crop name
    - Confidence: High / Medium / Low

    LEAF CONDITION
    - Healthy / Disease Detected / Pest Attack / Nutrient Deficiency

    DISEASE ANALYSIS
    - Disease name
    - Category: Fungal / Bacterial / Viral / Pest / Nutrient
    - Stage: Early / Moderate / Severe

    PRIORITY STATUS
    🟢 Normal – no action needed (Use only if Healthy)
    🟡 Watch – monitor closely (Use for Early stage or minor issues)
    🔴 Urgent – treat immediately (Use for Moderate/Severe or high risk)

    WHY THIS PROBLEM OCCURRED
    - Briefly explain (Weather, Watering, Soil, or Pest reason).

    KEY ACTION BLOCK
    Disease Name:
    Severity:
    What to Do Today:
    Medicine Name:

    TREATMENT GUIDANCE
    Organic Treatment:
    - Remedy and Dosage.
    Chemical Treatment:
    - Indian medicine name, Dosage, and Spray interval.

    DO NOT DO
    - Common mistakes to avoid.

    RECOVERY & PREVENTION
    - Expected recovery time and signs of improvement.
    - Simple prevention tips.

    FINAL SHORT ADVICE
    - 1–2 sentences of reassurance.
    """
    if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
        # Fallback simulated diagnosis
        return """CROP IDENTIFICATION
- Tomato
- Confidence: High

LEAF CONDITION
- Disease Detected

DISEASE ANALYSIS
- Early Blight (Fungal)
- Category: Fungal
- Stage: Moderate

PRIORITY STATUS
🔴 Urgent – treat immediately

WHY THIS PROBLEM OCCURRED
- High humidity levels and wet leaf surfaces created a favorable environment for fungal spores to colonize.

KEY ACTION BLOCK
Disease Name: Early Blight
Severity: Moderate
What to Do Today: Prune infected lower leaves and apply organic copper fungicide.
Medicine Name: Mancozeb or Copper Oxychloride

TREATMENT GUIDANCE
Organic Treatment:
- Spray neem oil (5ml/L of water) or baking soda solution.
Chemical Treatment:
- Spray Mancozeb (2g/L of water) once every 10 days.

DO NOT DO
- Avoid overhead watering as splash-back spreads the fungal spores to healthy leaves.

RECOVERY & PREVENTION
- Recovery expected in 7-14 days.
- Ensure crop spacing for aeration and rotate crops yearly.

FINAL SHORT ADVICE
- This problem is common and controllable. Timely action will protect your crop."""

    try:
        model = genai.GenerativeModel(VISION_MODEL)
        response = await model.generate_content_async([
            prompt_text,
            {"mime_type": "image/jpeg", "data": file_bytes}
        ])
        return response.text
    except Exception as e:
        print(f"ERROR leaf prediction: {e}")
        return f"Leaf diagnostic services are offline or timed out: {e}"

async def translate_disease_report(text: str, target_lang: str) -> str:
    prompt = f"""
    Translate the following Crop Disease Analysis report into {target_lang}.
    Maintain the "Govt agriculture style" and farmer-friendly tone.
    Ensure all technical terms are explained simply.
    Do not change the meaning or the structure of the report.
    Keep the original headings but translated.
    Output only the translated text, no other comments.

    Report Text:
    {text}
    """
    if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
        return f"[{target_lang} Translation Unavailable] {text}"

    try:
        model = genai.GenerativeModel(TEXT_MODEL)
        response = await model.generate_content_async(prompt)
        return response.text
    except Exception as e:
        print(f"ERROR translation: {e}")
        return text

async def ask_leaf_followup_chat(question: str, report_context: str) -> str:
    prompt = f"""
    The user has a follow-up question about their plant which was just analyzed.
    Original Analysis:
    {report_context}

    User Question:
    {question}

    RULES:
    - Answer ONLY related to this leaf & original result.
    - Keep answers short and practical.
    - Do not repeat the full report.
    - Be supportive and clear.
    - If the question is unrelated, politely redirect to the report.
    """
    if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
        return "Leaf chat is offline. Please configure your API key."

    try:
        model = genai.GenerativeModel(TEXT_MODEL)
        response = await model.generate_content_async(prompt)
        return response.text
    except Exception as e:
        print(f"ERROR leaf followup: {e}")
        return f"I couldn't answer that followup: {e}"

async def generate_weather_intelligence(city: str, weather_info: dict) -> dict:
    fallback_data = {
        "summary": f"Weather in {city} is moderate and suitable for farming.",
        "what_to_wear": "Wear standard comfortable farming clothes, a hat for sun protection, and carry water.",
        "agri_impact": "Good conditions for general field work. Ensure regular irrigation based on crop requirements.",
        "fun_fact": "Farmers in India have used weather forecasts since ancient times through traditional scriptures like 'Panchangam'.",
        "advice": f"🌡️ Temperature advice: Moderate temperatures around {weather_info.get('main', {}).get('temp', 30)}°C are ideal. Monitor soil moisture.\n💧 Humidity: Humidity is at {weather_info.get('main', {}).get('humidity', 50)}%. Keep crops well aerated to avoid pests.\n💨 Wind: Calm wind conditions. Safe for pesticide spraying.\n🌱 Crop: Suitable time for fertilizer application."
    }

    if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
        return fallback_data

    try:
        prompt = f"""
        Analyze the current weather data for {city}:
        {json.dumps(weather_info)}

        Your response must be a single, valid JSON object.
        Use this exact structure:
        {{
          "summary": "Short 1-2 sentence description of today's weather.",
          "what_to_wear": "Suggestions on what the farmer should wear or carry (e.g., hat, raincoat, boots) given these conditions.",
          "agri_impact": "How this weather affects farming operations, pesticide spraying, harvesting, and irrigation.",
          "fun_fact": "A short, interesting agricultural or weather-related trivia.",
          "advice": "🌡️ Temperature advice: [details].\\n💧 Humidity advice: [details].\\n💨 Wind warning: [details].\\n🌱 Crop advice: [details]."
        }}
        Ensure "advice" is a single string with newline characters (\\n) separating each section.
        Output only the raw JSON. No markdown, no backticks.
        """
        model = genai.GenerativeModel(TEXT_MODEL)
        response = await model.generate_content_async(prompt)
        result = extract_json(response.text)
        
        if "advice" not in result:
            result["advice"] = f"🌡️ Temp: {result.get('summary', 'Moderate')}\n💧 Humidity: {weather_info.get('main', {}).get('humidity', 'N/A')}%\n🌱 Agri impact: {result.get('agri_impact', 'Monitor crops.')}"
        return result
    except Exception as e:
        print(f"ERROR weather intelligence: {e}")
        return fallback_data

async def generate_cultivation_plan(land: str, unit: str, season: str, soil: str, location: str, budget: str) -> dict:
    mock_planner_data = {
        "summary": f"Based on your land area of {land} {unit} and the {season} season in {location}, the AI has recommended a strategic crop cultivation plan. Soil: {soil}, Budget: {'₹' + budget if budget else 'N/A'}.",
        "crops": [
            {
                "name": "High-Yield Tomato",
                "season": season,
                "estimated_yield": "Approx. 12-15 Tonnes per Acre",
                "estimated_cost": f"{int(float(budget)*0.4) if budget.replace('.','',1).isdigit() else 30000}",
                "expected_profit": f"{int(float(budget)*0.8) if budget.replace('.','',1).isdigit() else 60000}",
                "description": f"Tomatoes are highly suitable for {location} during the {season} season in {soil}.",
                "tips": "Use stakes to support tomato vines and protect them from fruit borer pests.",
                "water_requirement": "Moderate (Drip irrigation is recommended)",
                "fertilizer": "NPK 19:19:19 during early growth, Potash during fruiting",
                "duration": "110-120 Days"
            },
            {
                "name": "Hybrid Maize",
                "season": season,
                "estimated_yield": "Approx. 2.5-3 Tonnes per Acre",
                "estimated_cost": f"{int(float(budget)*0.2) if budget.replace('.','',1).isdigit() else 15000}",
                "expected_profit": f"{int(float(budget)*0.4) if budget.replace('.','',1).isdigit() else 30000}",
                "description": f"Maize is a hardy crop that grows exceptionally well in {soil} in {location}.",
                "tips": "Ensure proper drainage as maize cannot tolerate waterlogging.",
                "water_requirement": "Low to Moderate",
                "fertilizer": "Urea and DAP in multiple split applications",
                "duration": "90-100 Days"
            }
        ]
    }

    if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
        return mock_planner_data

    try:
        prompt = f"""
        You are a master agricultural planner for India. Recommend crops for a farm.
        
        **Farm Details:**
        - **Land Area:** {land} {unit}
        - **Season:** {season}
        - **Soil Type:** {soil}
        - **Location:** {location}, India
        - **Budget:** {budget if budget else "Flexible"} INR
        
        Your entire response MUST be a single, valid JSON object with no markdown or extra text.
        Use this exact structure:
        {{
          "summary": "A brief overview summary of recommendations for this farm (2-3 sentences).",
          "crops": [
            {{
              "name": "Crop Name",
              "season": "Growing season",
              "estimated_yield": "e.g. 10-12 Tonnes",
              "estimated_cost": "Estimated cost in INR, e.g. 35000",
              "expected_profit": "Estimated net profit in INR, e.g. 70000",
              "description": "Short explanation of why it is suitable for this soil and location.",
              "tips": "Important cultivation tips.",
              "water_requirement": "Water requirements.",
              "fertilizer": "Fertilizer suggestion.",
              "duration": "e.g. 120 Days"
            }}
          ]
        }}
        Provide 2-3 suitable crop recommendations. Output only raw JSON.
        """
        model = genai.GenerativeModel(TEXT_MODEL)
        response = await model.generate_content_async(prompt)
        return extract_json(response.text)
    except Exception as e:
        print(f"ERROR general cultivation plan: {e}")
        return mock_planner_data

async def generate_specific_crop_schedule(crop: str, area: str, location: str, current_season: str) -> dict:
    fallback_plan = {
        "plan_summary": {
            "title": f"Cultivation Plan for {crop} ({area} Acres) in {location}",
            "suitability": f"{crop.title()} is well suited for cultivation in {location} during the current season."
        },
        "cost_and_profit_estimation": {
            "total_estimated_cost": "Approx. ₹40,000 - ₹50,000 total",
            "cost_breakdown": [
                {"item": "Seeds & Preparation", "cost": "₹10,000"},
                {"item": "Fertilizers & Nutrients", "cost": "₹15,000"},
                {"item": "Irrigation & Crop Protection", "cost": "₹10,000"},
                {"item": "Labor & Harvesting", "cost": "₹15,000"}
            ],
            "estimated_yield": "Approx. 8-10 Tonnes",
            "estimated_profit": "Approx. ₹80,000 - ₹1,20,000 potential profit"
        },
        "step_by_step_guide": {
            "timeline_weeks": "12-16 Weeks",
            "steps": [
                {"stage": "Week 1-2: Soil Preparation", "action": f"Plough the land thoroughly. Mix organic manure/compost into the soil. Ensure good drainage for {crop}."},
                {"stage": "Week 3-4: Sowing/Transplanting", "action": f"Plant {crop} seeds or seedlings at recommended spacing. Apply mild initial watering."},
                {"stage": "Week 5-10: Active growth", "action": "Weed regularly. Apply nitrogenous fertilizers. Keep soil moist but not waterlogged."},
                {"stage": "Week 11-13: Flowering & Fruiting", "action": "Ensure adequate water supply. Monitor for pests and spray organic neem oil if needed."},
                {"stage": "Week 14-16: Harvesting", "action": f"Harvest {crop} at peak maturity. Keep in a dry, shaded place before marketing."}
            ]
        }
    }

    if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY.startswith("your_"):
        return fallback_plan

    try:
        prompt = f"""
        As a master agricultural planner for India, create a highly detailed and practical farming plan.

        **Farmer's Request:**
        - **Crop:** {crop}
        - **Land Area:** {area} acres
        - **Location:** Near {location}, India
        - **Current Agricultural Season:** {current_season}

        **Your Task:**
        Generate a comprehensive plan. Your entire response MUST be a single, valid JSON object with no markdown or other text.
        Use this exact nested structure:
        {{
          "plan_summary": {{
            "title": "A catchy title for the plan, e.g., 'High-Yield {crop} Farming Plan for {area} Acres'",
            "suitability": "A brief sentence on how suitable {crop} is for {location} in the {current_season}."
          }},
          "cost_and_profit_estimation": {{
            "total_estimated_cost": "Provide a single, total estimated cost for the entire {area} acres for one crop cycle. Example: 'Approx. ₹90,000 - ₹1,10,000 total'.",
            "cost_breakdown": [
              {{"item": "Seeds/Saplings", "cost": "e.g., ₹15,000"}},
              {{"item": "Land Preparation", "cost": "e.g., ₹10,000"}},
              {{"item": "Fertilizers & Manure", "cost": "e.g., ₹25,000"}},
              {{"item": "Pesticides/Insecticides", "cost": "e.g., ₹10,000"}},
              {{"item": "Labor (Planting, Weeding, Harvesting)", "cost": "e.g., ₹30,000"}},
              {{"item": "Irrigation & Other", "cost": "e.g., ₹10,000"}}
            ],
            "estimated_yield": "An estimated total yield from the {area} acres, e.g., 'Approx. 20-25 Tonnes'.",
            "estimated_profit": "A potential profit estimation after selling the yield, e.g., 'Approx. ₹1,50,000 - ₹2,00,000'."
          }},
          "step_by_step_guide": {{
            "timeline_weeks": "Estimated duration of the crop cycle in weeks, e.g., '12-14 Weeks'.",
            "steps": [
              {{"stage": "Week 1-2: Preparation", "action": "Detailed actions for land preparation, soil testing, and manure application."}},
              {{"stage": "Week 3: Planting", "action": "Instructions on planting technique, spacing, and initial irrigation."}},
              {{"stage": "Week 4-8: Growth & Care", "action": "Guidance on fertilization schedule, weeding, and pest monitoring."}},
              {{"stage": "Week 9-11: Flowering & Fruiting", "action": "Specific care needed during this critical stage, like nutrient management."}},
              {{"stage": "Week 12-14: Harvesting", "action": "Instructions on how to harvest properly to maximize yield and quality."}}
            ]
          }}
        }}
        """
        model = genai.GenerativeModel(TEXT_MODEL)
        response = await model.generate_content_async(prompt)
        return extract_json(response.text)
    except Exception as e:
        print(f"ERROR specific crop planner: {e}")
        return fallback_plan
