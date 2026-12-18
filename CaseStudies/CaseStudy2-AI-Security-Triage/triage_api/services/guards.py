from fastapi import Header, HTTPException, status

ALLOWED_ROLES = {"analyst", "admin"}


async def verify_security_clearance(
    x_user_role: str = Header(default="analyst", alias="X-User-Role"),
) -> str:
    role = x_user_role.strip().lower()
    if role not in ALLOWED_ROLES:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Insufficient security clearance",
        )
    return role
