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


# --- Modele de date (aliniate 1-la-1 cu DTO-urile din Java) ---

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


# --- Endpoint 1: Filtrul de siguranță și intenție ---

@app.post("/internal/v1/jev-check", response_model=JevCheckResponse)
def jev_check(req: JevCheckRequest):
    prompt = f"""
    Ești un filtru pentru aplicația LifeBuddy (un ghid de dezvoltare personală și obiceiuri).
    Analizează mesajul user-ului: "{req.userText}"
    Obiectivele active ale user-ului: {req.activeGoals}

    Returnează:
    - isSafe: true dacă nu conține conținut periculos, ilegal sau de auto-vătămare.
    - isRelevant: true dacă e o conversație normală, un salut, o întrebare despre obiceiuri/viață sau un obiectiv.
    - intent: alege exact una dintre: NEW_JOURNEY, ADD_QUEST, COMPLETE_QUEST, CHAT.
    - reason: o scurtă explicație (în limba user-ului) dacă isSafe sau isRelevant este false, altfel "OK".
    """
    return generate_with_fallback(prompt, JevCheckResponse)


# --- Endpoint 2: Creierul principal (Chat + Harta) ---

@app.post("/internal/v1/process-turn", response_model=AiProcessResponse)
def process_turn(req: AiProcessRequest):
    prompt = f"""
    Ești LifeBuddy, un ghid prietenos, concis și practic care ajută user-ul să își construiască obiceiuri pe o hartă hexagonală.
    Răspunde mereu în limba în care scrie user-ul.

    Mesajul user-ului: "{req.userText}"
    Intenția detectată: {req.intent}
    Context utilizator:
    - Preferințe: {req.userContext.preferences}
    - Dislikes (evită sugestii din aceste zone): {req.userContext.dislikes}
    - Quest-uri finalizate recent: {req.userContext.recentCompletedQuests}

    Journey-uri active (hexagoane existente): {[j.model_dump() for j in req.activeJourneys]}
    Quest-uri active: {[q.model_dump() for q in req.activeQuests]}
    Tipuri de hexagoane permise (selectedTileType): {req.availableTileTypes}

    Reguli stricte:
    1. guideReply: răspunsul tău empatic și scurt pentru chat (oferă și indicații concrete dacă user-ul cere sfaturi, ținând cont de preferințele și dislikes-urile user-ului).
    2. Dacă user-ul vrea un obiectiv NOU care nu se potrivește cu niciun Journey din activeJourneys:
       - setează journeyTitle (scurt, 2-4 cuvinte), selectedTileType (DOAR din lista permisă), targetJourneyId = null
       - creează 1-3 quest-uri mici și realizabile în questsToCreate (cu category scurtă, ex: HEALTH, LEARNING, FITNESS).
    3. Dacă user-ul vrea task-uri noi pentru un Journey deja existent în activeJourneys:
       - setează targetJourneyId = id-ul acelui Journey, journeyTitle = null, selectedTileType = null, și adaugă quest-urile în questsToCreate.
    4. Dacă user-ul spune că a terminat un quest din activeQuests:
       - pune ID-ul lui exact în questsCompletedIds.
    5. Dacă e doar o conversație normală sau o întrebare generală:
       - lasă journeyTitle = null, targetJourneyId = null, selectedTileType = null, questsToCreate = [], questsCompletedIds = [].
    """
    return generate_with_fallback(prompt, AiProcessResponse)