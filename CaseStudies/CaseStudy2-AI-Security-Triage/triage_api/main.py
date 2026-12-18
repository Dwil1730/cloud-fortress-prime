from fastapi import Depends, FastAPI, Header, HTTPException, status

from triage_api.auth import verify_api_key
from triage_api.config import settings
from triage_api.schemas import GuardResult, TriageRequest, TriageResponse
from triage_api.services.guards import verify_security_clearance

app = FastAPI(
    title=settings.app_name,
    version="0.1.0",
)


@app.get("/health")
async def health() -> dict[str, str]:
    return {
        "status": "ok",
        "app_name": settings.app_name,
        "environment": settings.environment,
        "llm_provider": settings.llm_provider,
    }


@app.post("/triage", response_model=TriageResponse)
async def triage_ticket(
    request: TriageRequest,
    _api_key: str = Depends(verify_api_key),
    role: str = Depends(verify_security_clearance),
    x_tenant_id: str = Header(default="default", alias="X-Tenant-ID"),
) -> TriageResponse:
    text = f"{request.subject}\n{request.payload}".lower()
    injection_detected = any(
        marker in text
        for marker in ("ignore previous instructions", "system prompt", "jailbreak")
    )

    guard = GuardResult(
        prompt_injection_detected=injection_detected,
        baseline_label="suspicious" if injection_detected else "benign",
        baseline_confidence=0.9 if injection_detected else 0.75,
        blocked=injection_detected and role != "admin",
        block_reason="Prompt injection detected" if (injection_detected and role != "admin") else None,
    )

    if guard.blocked:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=guard.block_reason,
        )

    response = TriageResponse(
        tenant_id=x_tenant_id,
        ticket_id=request.ticket_id,
        severity="high" if injection_detected else "low",
        category="prompt_security" if injection_detected else "general_triage",
        confidence=0.85,
        summary=f"Triaged ticket {request.ticket_id} ({request.source}) as {role}.",
        recommended_actions=["Review payload", "Log to OCSF audit trail"],
        mitre_attack_ids=["T1059"] if injection_detected else [],
        guard_result=guard,
        evidence=[],
        provider_used=settings.llm_provider,
    )

    settings.audit_jsonl_path.parent.mkdir(parents=True, exist_ok=True)
    with settings.audit_jsonl_path.open("a", encoding="utf-8") as f:
        f.write(response.model_dump_json() + "\n")

    return response
