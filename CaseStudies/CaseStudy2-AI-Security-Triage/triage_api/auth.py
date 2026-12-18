import hmac
import os
from fastapi import Header, HTTPException, status


async def verify_api_key(x_api_key: str | None = Header(default=None, alias="X-API-Key")):
    expected_key = os.getenv("TRIAGE_API_KEY")
    if not expected_key:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="TRIAGE_API_KEY is not configured",
        )
    if not x_api_key or not hmac.compare_digest(x_api_key, expected_key):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or missing API Key",
        )
    return x_api_key
