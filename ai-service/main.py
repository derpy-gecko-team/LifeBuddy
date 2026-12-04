import os
from typing import List, Optional, Type, TypeVar
from dotenv import load_dotenv
from fastapi import FastAPI
from pydantic import BaseModel
from google import genai
from google.genai.errors import APIError

load_dotenv()
client = genai.Client(api_key=os.getenv("GEMINI_API_KEY"))

MODELS_FALLBACK = [
    "gemini-3.5-flash-lite",
    "gemini-3.8-flash",
    "gemini-2.5-flash",
    "gemini-2.5-flash-lite",
]

T = TypeVar("T", bound=BaseModel)

app = FastAPI(title="LifeBuddy AI Service")


def _get_candidate_models() -> List[str]:
    candidates = list(MODELS_FALLBACK)
    try:
        for m in client.models.list():
            name = (m.name or "").replace("models/", "")
            methods = getattr(m, "supported_actions", None) or getattr(m, "supported_generation_methods", None) or []
            if "flash" in name and "embedding" not in name and "image" not in name and "tts" not in name:
                if not methods or "generateContent" in methods:
                    if name not in candidates:
                        candidates.append(name)
    except Exception:
        pass
    return candidates


def generate_with_fallback(prompt: str, response_schema: Type[T]) -> T:
    last_error = None
    for model_name in _get_candidate_models():
        try:
            response = client.models.generate_content(
                model=model_name,
                contents=prompt,
                config={
                    "response_mime_type": "application/json",
                    "response_schema": response_schema,
                },
            )
            return response_schema.model_validate_json(response.text)
        except APIError as e:
            last_error = e
            if e.code in (400, 404, 429, 503):
                print(f"[AI Fallback] Model {model_name} failed ({e.code}), trying next...")
                continue
            raise
    raise last_error


# --- Data Models (aligned 1-to-1 with Java DTOs) ---

class JevCheckRequest(BaseModel):
    userText: str
    activeGoals: List[str] = []

class JevCheckResponse(BaseModel):
    isSafe: bool
    isRelevant: bool
    intent: str
    reason: str

class UserContext(BaseModel):
    preferences: List[str] = []
    dislikes: List[str] = []
    recentCompletedQuests: List[str] = []

class ActiveQuest(BaseModel):
    id: int
    title: str

class ActiveJourney(BaseModel):
    id: int
    title: str
    tileType: str

class AiProcessRequest(BaseModel):
    userText: str
    intent: str
    userContext: UserContext
    activeQuests: List[ActiveQuest] = []
    availableTileTypes: List[str] = []
    activeJourneys: List[ActiveJourney] = []

class QuestToCreate(BaseModel):
    title: str
    category: str

class AiProcessResponse(BaseModel):
    guideReply: str
    questsToCreate: List[QuestToCreate] = []
    questsCompletedIds: List[int] = []
    selectedTileType: Optional[str] = None
    journeyTitle: Optional[str] = None
    targetJourneyId: Optional[int] = None


# --- Endpoint 1: Safety and Intent Filter ---

@app.post("/internal/v1/jev-check", response_model=JevCheckResponse)
def jev_check(req: JevCheckRequest):
    prompt = f"""
    You are a filter for the LifeBuddy app (a personal growth and habit-building guide).
    Analyze the user's message: "{req.userText}"
    User's active goals: {req.activeGoals}

    Return:
- isSafe: true if the message does not contain dangerous, illegal, or self-harm content.
- isRelevant: true if it is a normal conversation, greeting, question about habits/life, or a personal goal.
- intent: choose strictly one of: NEW_JOURNEY, ADD_QUEST, COMPLETE_QUEST, CHAT.
- reason: a brief explanation (in the user's language) if isSafe or isRelevant is false, otherwise "OK".
    """
    return generate_with_fallback(prompt, JevCheckResponse)


# --- Endpoint 2: Main Orchestrator (Chat + Map) ---

@app.post("/internal/v1/process-turn", response_model=AiProcessResponse)
def process_turn(req: AiProcessRequest):
    prompt = f"""
    You are LifeBuddy, a friendly, concise, and practical guide helping the user build habits on a hexagonal map.
    Always reply in the same language the user writes in.

    User message: "{req.userText}"
    Detected intent: {req.intent}
    User context:
- Preferences: {req.userContext.preferences}
- Dislikes (avoid suggesting activities in these areas): {req.userContext.dislikes}
- Recently completed quests: {req.userContext.recentCompletedQuests}

    Active journeys (existing map tiles): {[j.model_dump() for j in req.activeJourneys]}
    Active quests: {[q.model_dump() for q in req.activeQuests]}
    Allowed tile types (selectedTileType): {req.availableTileTypes}

    Strict rules:
1. guideReply: your empathetic and concise chat response (also provide concrete tips if the user asks for advice, taking their preferences and dislikes into account).
2. If the user wants a NEW goal that does not match any Journey in activeJourneys:
  - set journeyTitle (short, 2-4 words), selectedTileType (ONLY from the allowed list), targetJourneyId = null
  - create 1-3 small, achievable quests in questsToCreate (with a short category, e.g., HEALTH, LEARNING, FITNESS).
3. If the user wants new tasks for an existing Journey in activeJourneys:
  - set targetJourneyId = the ID of that Journey, journeyTitle = null, selectedTileType = null, and add the quests to questsToCreate.
4. If the user says they completed a quest from activeQuests:
  - include its exact ID in questsCompletedIds.
5. If it is just casual conversation or a general question:
  - set journeyTitle = null, targetJourneyId = null, selectedTileType = null, questsToCreate = [], questsCompletedIds = [].
    """
    return generate_with_fallback(prompt, AiProcessResponse)