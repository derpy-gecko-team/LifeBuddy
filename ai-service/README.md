# LifeBuddy AI service

A small FastAPI service that the backend calls for the guide chat. It uses Google Gemini.

| Endpoint | What it does |
|---|---|
| `POST /internal/v1/jev-check` | Checks that a message is safe and on topic, and detects what the user wants (`NEW_JOURNEY`, `ADD_QUEST`, `COMPLETE_QUEST`, `CHAT`) |
| `POST /internal/v1/process-turn` | Writes the guide's reply and decides which quests and journeys to create or complete |

## Setup

1. Install Python 3.10 or newer.
2. Create a virtual environment and install the dependencies (inside `ai-service`):

   ```bash
   python -m venv venv

   # Windows
   venv\Scripts\activate
   # macOS / Linux
   source venv/bin/activate

   pip install -r requirements.txt
   ```

3. Add your Gemini API key. Copy `.env.example` to `.env`
   (Windows: `copy .env.example .env`, macOS / Linux: `cp .env.example .env`)
   and set `GEMINI_API_KEY`. You can create a key at https://aistudio.google.com/apikey.

   > [!IMPORTANT]
   > The service does not start without `GEMINI_API_KEY`.
   > `.env` is in `.gitignore`: never commit your key.

4. Run it on port 8000:

   ```bash
   uvicorn main:app --reload --port 8000
   ```

   Check that it is up at http://localhost:8000/docs.

## Connect the backend

The backend only calls this service when `AI_MOCK=false`. The default is `true`, and then the guide
just answers with a mock echo. Set it in `backend/.env` (or as an environment variable) and restart the backend:

```properties
AI_MOCK=false
```

The backend looks for the service at `AI_SERVICE_URL`, which defaults to `http://localhost:8000`.

## Troubleshooting

- **The guide says "(mock) Great, I heard: ...":** the backend is still in mock mode. Set `AI_MOCK=false`.
- **The guide says "Your guide is resting right now":** the backend could not get an answer from this
  service. Check that `uvicorn` is running and look at its terminal for the error.
- **`[AI Fallback] Model ... failed (400)` for every model:** usually an invalid API key.
- **`[AI Fallback] Model ... failed (429)`:** that model's rate limit or free quota is used up. The service
  tries the next model on its own.
