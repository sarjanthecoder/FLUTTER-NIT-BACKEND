from pydantic import BaseModel, Field
from typing import Dict, Any, Optional, List

class ChatbotRequest(BaseModel):
    question: str = Field(..., description="The user's question to the Agro Assistant")

class VoiceIntelligenceRequest(BaseModel):
    transcript: str = Field(..., description="Speech-to-text transcript from user voice input")

class ExplainResultsRequest(BaseModel):
    type: str = Field("general", description="The context type of the results (e.g. weather, prices)")
    data: Dict[str, Any] = Field(default_factory=dict, description="Raw JSON data to be explained")

class RazorpayOrderRequest(BaseModel):
    amount: int = Field(..., description="Amount in paise (1 INR = 100 paise)")
    receipt: Optional[str] = Field("receipt_123", description="Receipt ID reference")

class RazorpayVerificationRequest(BaseModel):
    razorpay_order_id: str
    razorpay_payment_id: str
    razorpay_signature: str

class TranslateReportRequest(BaseModel):
    text: str = Field(..., description="The disease report text to translate")
    language: str = Field("English", description="Target language (Tamil, Hindi, English)")

class LeafFollowupRequest(BaseModel):
    question: str = Field(..., description="Followup question about the diagnosed crop leaf")
    report: str = Field(..., description="Original report context")

class WeatherIntelligenceRequest(BaseModel):
    weather: Dict[str, Any] = Field(default_factory=dict, description="Raw weather response details")
    city: str = Field("Unknown Location", description="City name")

class CultivationPlannerRequest(BaseModel):
    land: str = Field("1", description="Land size value")
    unit: str = Field("Acres", description="Land size unit (Acres/Cents)")
    season: str = Field("Kharif", description="Agricultural season (Kharif/Rabi/Zaid)")
    soil: str = Field("General Red soil", description="Soil type")
    location: str = Field("Coimbatore", description="City or region name")
    budget: str = Field("", description="Budget in INR")
