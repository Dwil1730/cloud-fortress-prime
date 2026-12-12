import asyncio
from fastapi import FastAPI
from guards import battle_guard, get_severity

app = FastAPI(title="AI Security Intelligence API")

@app.get("/")
def health():
    return {"status": "running"}

@app.post("/ingest")
def ingest(event: dict):

    message = event["message"]

    result = asyncio.run(battle_guard(message, "api-session"))

    return {
        "verdict": result[0],
        "reason": result[1],
        "severity": get_severity(result[0], result[1])
    }
