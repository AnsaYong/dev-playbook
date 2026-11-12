"""Versioned API routes, mounted under /api/v1 (stage 04). Add your routers here."""

from fastapi import APIRouter

from app.security import CurrentPrincipal

router = APIRouter()


@router.get("/me")
def me(principal: CurrentPrincipal) -> dict[str, object]:
    """Sample authenticated endpoint."""
    return {"username": principal.username, "roles": list(principal.roles)}
