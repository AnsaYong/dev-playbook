"""Versioned API routes, mounted under /api/v1 (stage 04). Add your routers here."""

from fastapi import APIRouter
from pydantic import BaseModel

from app.security import CurrentPrincipal

router = APIRouter()


class Me(BaseModel):
    """The shape of `GET /api/v1/me`. It is the API contract: `scripts/api-diff.sh` compares it."""

    username: str
    roles: list[str]


@router.get("/me")
def me(principal: CurrentPrincipal) -> Me:
    """Sample authenticated endpoint."""
    return Me(username=principal.username, roles=list(principal.roles))
