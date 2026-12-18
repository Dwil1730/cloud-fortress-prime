from datetime import datetime, timezone
from typing import Any, Literal
from uuid import uuid4
from pydantic import BaseModel, ConfigDict, Field


class StrictModel(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


class TriageRequest(StrictModel):
    ticket_id: str = Field(..., min_length=1, max_length=128)
    source: str = Field(default="api", max_length=64)
    subject: str = Field(..., min_length=1, max_length=512)
    payload: str = Field(..., min_length=1, max_length=50000)
    metadata: dict[str, Any] = Field(default_factory=dict)


class GuardResult(StrictModel):
    decoded_obfuscation: bool = False
    pii_redacted_count: int = Field(default=0, ge=0)
    prompt_injection_detected: bool = False
    matched_cisa_iocs: list[str] = Field(default_factory=list)
    baseline_label: str
    baseline_confidence: float = Field(..., ge=0.0, le=1.0)
    judge_verified: bool | None = None
    blocked: bool = False
    block_reason: str | None = None


class RetrievedEvidence(StrictModel):
    chunk_id: str
    source_doc: str
    similarity_score: float = Field(..., ge=0.0, le=1.0)
    excerpt: str


class TriageResponse(StrictModel):
    trace_id: str = Field(default_factory=lambda: str(uuid4()))
    tenant_id: str
    ticket_id: str
    severity: Literal["informational", "low", "medium", "high", "critical"]
    category: str
    confidence: float = Field(..., ge=0.0, le=1.0)
    summary: str
    recommended_actions: list[str] = Field(default_factory=list)
    mitre_attack_ids: list[str] = Field(default_factory=list)
    guard_result: GuardResult
    evidence: list[RetrievedEvidence] = Field(default_factory=list)
    provider_used: Literal["groq", "ollama"]
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))


class AuditEventOCSF(StrictModel):
    class_uid: int = 2004
    category_uid: int = 2
    activity_id: int = 1
    time: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    trace_id: str
    tenant_id: str
    actor_role: Literal["analyst", "admin"]
    payload_sha256: str
    guard_triggers: list[str] = Field(default_factory=list)
    cited_chunk_ids: list[str] = Field(default_factory=list)
    verdict_severity: Literal["informational", "low", "medium", "high", "critical"]
    blocked: bool = False
