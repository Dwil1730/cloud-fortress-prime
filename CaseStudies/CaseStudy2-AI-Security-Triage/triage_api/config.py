from pathlib import Path
from typing import Literal
from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # Service and Environment
    app_name: str = "AI Security Triage API"
    environment: Literal["dev", "staging", "prod"] = "dev"
    log_level: str = "INFO"

    # LLM Backend Selection
    llm_provider: Literal["groq", "ollama"] = "groq"
    groq_api_key: SecretStr | None = None
    groq_model: str = "llama-3.3-70b-versatile"
    ollama_base_url: str = "http://localhost:11434"
    ollama_model: str = "llama3.1:8b"
    llm_timeout_seconds: float = 30.0

    # Retrieval, Baseline ML, and Threat Intel
    faiss_base_dir: Path = Path("data/faiss_tenants")
    baseline_model_path: Path = Path("models/baseline_tfidf_svm.joblib")
    cisa_ioc_feed_url: str = "https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json"
    cisa_cache_ttl_seconds: int = 3600

    # Auth and Rate Limiting
    auth_mode: Literal["api_key", "oidc"] = "api_key"
    oidc_issuer_url: str | None = None
    oidc_audience: str | None = None
    rate_limit_rpm: int = Field(default=60, ge=1)

    # Audit Sink Toggles
    audit_jsonl_enabled: bool = True
    audit_jsonl_path: Path = Path("logs/audit_ocsf.jsonl")
    audit_supabase_enabled: bool = False
    supabase_url: str | None = None
    supabase_service_key: SecretStr | None = None


settings = Settings()
