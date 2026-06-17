import os
import base64
import hmac
import hashlib
import httpx
from fastapi import APIRouter, HTTPException
from backend.config.settings import settings
from backend.models.schemas import RazorpayOrderRequest, RazorpayVerificationRequest

router = APIRouter()

@router.post("/create-razorpay-order")
async def create_razorpay_order(req: RazorpayOrderRequest):
    try:
        amount = req.amount
        receipt = req.receipt
        
        key_id = settings.RAZORPAY_KEY_ID
        key_secret = settings.RAZORPAY_KEY_SECRET
        
        # If credentials are not set, return a mock order ID
        if not key_id or not key_secret or key_id.startswith("mock") or key_secret.startswith("mock") or key_id == "" or key_secret == "":
            print("INFO: Razorpay keys not configured. Returning mock payment session.")
            return {
                "order_id": "order_mock_" + os.urandom(8).hex(),
                "amount": amount,
                "currency": "INR",
                "key_id": "rzp_test_mockkeyid12345",
                "mock": True
            }
            
        # Call Razorpay API
        url = "https://api.razorpay.com/v1/orders"
        payload = {
            "amount": amount,
            "currency": "INR",
            "receipt": receipt
        }
        
        auth_str = f"{key_id}:{key_secret}"
        auth_bytes = auth_str.encode("utf-8")
        auth_b64 = base64.b64encode(auth_bytes).decode("utf-8")
        headers = {
            "Authorization": f"Basic {auth_b64}",
            "Content-Type": "application/json"
        }
        
        client = httpx.AsyncClient()
        try:
            response = await client.post(url, json=payload, headers=headers)
            if response.status_code == 200:
                order_data = response.json()
                return {
                    "order_id": order_data.get("id"),
                    "amount": order_data.get("amount"),
                    "currency": "INR",
                    "key_id": key_id,
                    "mock": False
                }
            else:
                print("RAZORPAY ERROR:", response.text)
                raise HTTPException(status_code=response.status_code, detail=f"Razorpay order failed: {response.text}")
        finally:
            await client.aclose()
            
    except Exception as e:
        print("ERROR IN CREATE ORDER:", e)
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/verify-razorpay-payment")
async def verify_razorpay_payment(req: RazorpayVerificationRequest):
    try:
        razorpay_order_id = req.razorpay_order_id
        razorpay_payment_id = req.razorpay_payment_id
        razorpay_signature = req.razorpay_signature
        
        key_id = settings.RAZORPAY_KEY_ID
        key_secret = settings.RAZORPAY_KEY_SECRET
        
        # Mock mode fallback
        if not key_secret or not key_id or key_id.startswith("mock") or key_secret.startswith("mock") or key_id == "" or key_secret == "" or razorpay_order_id.startswith("order_mock_"):
            print("INFO: Mock signature verification succeeded.")
            return {"status": "success", "message": "Payment verified (mock mode)"}
            
        # Real signature verification
        msg = f"{razorpay_order_id}|{razorpay_payment_id}".encode("utf-8")
        generated_signature = hmac.new(
            key_secret.encode("utf-8"),
            msg,
            hashlib.sha256
        ).hexdigest()
        
        if generated_signature == razorpay_signature:
            return {"status": "success", "message": "Payment verified successfully"}
        else:
            raise HTTPException(status_code=400, detail="Invalid signature")
    except Exception as e:
        print("ERROR IN VERIFY PAYMENT:", e)
        raise HTTPException(status_code=500, detail=str(e))
