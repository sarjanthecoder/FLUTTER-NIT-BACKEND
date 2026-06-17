from fastapi import APIRouter, HTTPException, Request, UploadFile, File, Depends
from typing import Dict, Any, List
from backend.firebase.connection import get_db
from backend.services.cloudinary_service import upload_image_to_cloudinary

router = APIRouter()

@router.post("/add-item", status_code=201)
async def add_item(request: Request, db=Depends(get_db)):
    if not db:
        raise HTTPException(status_code=500, detail="Database not initialized.")
        
    try:
        data = await request.json()
        if not data:
            raise HTTPException(status_code=400, detail="No data received in request.")
            
        # Add to Firestore collection
        doc_ref = db.collection('products').document()
        # Set the document contents
        doc_ref.set(data)
        return {"success": True, "message": "Item added successfully", "id": doc_ref.id}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to add item: {str(e)}")

@router.get("/get-items")
async def get_items(db=Depends(get_db)):
    if not db:
        raise HTTPException(status_code=500, detail="Database not initialized.")
        
    try:
        products_ref = db.collection('products').limit(100).stream()
        products_list = []
        for doc in products_ref:
            product_data = doc.to_dict()
            product_data['id'] = doc.id
            products_list.append(product_data)
        return products_list
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to retrieve items: {str(e)}")

@router.post("/upload-item-image")
async def upload_item_image(item_image: UploadFile = File(...)):
    try:
        url = await upload_image_to_cloudinary(item_image, "agri_assistant_items")
        return {"imageUrl": url}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to upload item image: {str(e)}")

@router.post("/upload-profile-image")
async def upload_profile_image(profile_image: UploadFile = File(...)):
    try:
        url = await upload_image_to_cloudinary(profile_image, "agro_assistant_profiles")
        return {"message": "Image uploaded successfully", "secure_url": url}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to upload profile image: {str(e)}")

@router.post("/upload-delivery-proof")
async def upload_delivery_proof(proof_image: UploadFile = File(...)):
    try:
        url = await upload_image_to_cloudinary(proof_image, "agro_delivery_proofs")
        return {"secure_url": url}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to upload delivery proof: {str(e)}")
