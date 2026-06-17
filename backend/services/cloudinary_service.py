import asyncio
import cloudinary
import cloudinary.uploader
from fastapi import UploadFile
from backend.config.settings import settings

# Configure Cloudinary
if settings.CLOUDINARY_CLOUD_NAME:
    try:
        cloudinary.config(
            cloud_name=settings.CLOUDINARY_CLOUD_NAME,
            api_key=settings.CLOUDINARY_API_KEY,
            api_secret=settings.CLOUDINARY_API_SECRET,
            secure=True
        )
        print("Cloudinary configured successfully in FastAPI.")
    except Exception as e:
        print(f"Error configuring Cloudinary: {e}")

async def upload_image_to_cloudinary(file: UploadFile, folder: str) -> str:
    """Uploads a file to Cloudinary in a separate thread to avoid blocking the async event loop."""
    if not settings.CLOUDINARY_CLOUD_NAME:
        raise ValueError("Cloudinary credentials are not configured in environment variables.")

    try:
        # Read the file contents
        contents = await file.read()
        
        # Define the synchronous upload function
        def sync_upload():
            return cloudinary.uploader.upload(
                contents,
                folder=folder,
                resource_type="auto"
            )
            
        # Run in threadpool
        loop = asyncio.get_running_loop()
        upload_result = await loop.run_in_executor(None, sync_upload)
        
        return upload_result.get('secure_url')
    except Exception as e:
        print(f"CLOUDINARY UPLOAD ERROR in folder '{folder}': {e}")
        raise e
