# Mudoo Smart Lyrics Engine — Backend Foundation

## 1. Scope of this Stage

This first iteration brings the infrastructure skeleton for the Smart Lyrics Engine:

- NestJS gateway + orchestration project scaffolded and wired to Redis (BullMQ), Firestore, and Supabase.
- FastAPI microservice scaffold (GPU-ready container) capable of receiving audio and returning stubbed responses.
- Shared contracts (OpenAPI/JSON schema) established.
- Local developer tooling via Docker Compose.
- CI checks (lint + unit test placeholders) ready to expand in later stages.

No AI processing logic yet—this is about setting up the plumbing, security hooks, and reproducible environments without touching the Flutter client.

---

## 2. Repository Layout (proposed)

```
smart-lyrics-engine/
├── apps/
│   ├── nest-gateway/            # NestJS HTTP API + BullMQ workers
│   └── whisper-service/         # FastAPI microservice (GPU optional)
├── packages/
│   └── shared-contracts/        # DTO typings (TypeScript + JSON schema)
├── infra/
│   ├── docker-compose.yml       # Redis, Firestore emulator, Supabase (local)
│   └── k8s/                     # (placeholder) manifests for prod later
├── .github/workflows/           # CI pipelines (lint/test/build)
└── docs/
    ├── ADRs/
    └── runbooks/
```

> :warning: Keep this backend repo separate from the Flutter app to avoid bloating the mobile workspace. Sync via shared contracts package (publishable via npm/Git registry) and API docs (OpenAPI).

---

## 3. Environment & Dependencies

| Component | Version | Purpose |
|-----------|---------|---------|
| Node.js   | 20.x LTS | NestJS runtime |
| NestJS    | 11.x    | HTTP API, queue orchestrator |
| Redis     | 7.x     | BullMQ queue backend |
| BullMQ    | 4.x     | Distributed job queue |
| Firestore | Emulator for dev | Metadata store |
| Supabase  | Local stack | Object storage for audio & lyrics payloads |
| Python    | 3.11+   | FastAPI microservice |
| FastAPI   | 0.111+  | AI microservice framework |
| Poetry    | 1.8+    | Python dependency mgmt (optional) |
| Docker    | 26+     | Container orchestration |

### Required environment variables (example `.env.example`)

```
# NestJS
PORT=3000
FIREBASE_PROJECT_ID=mudoo-dev
FIREBASE_CLIENT_EMAIL=...
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n"
SUPABASE_URL=https://xyz.supabase.co
SUPABASE_SERVICE_KEY=...
REDIS_URL=redis://redis:6379
QUEUE_NAME=lyrics-jobs
JWT_AUDIENCE=mudoo-clients
JWT_ISSUER=mudoo-auth

# FastAPI microservice
FASTAPI_PORT=8000
MODEL_CACHE_DIR=/models
ALLOW_CPU_FALLBACK=false
SUPABASE_UPLOAD_URL=https://xyz.supabase.co/storage/v1/object
SUPABASE_SERVICE_KEY=...
```

> Use secrets management (e.g., Doppler, Vault) in production. For local dev, provide `.env.local` ignored by git.

---

## 4. Docker Compose (dev stack)

Create `infra/docker-compose.yml`:

```yaml
version: "3.9"
services:
  redis:
    image: redis:7-alpine
    ports: ["6379:6379"]
  firestore:
    image: gcr.io/google.com/cloudsdktool/cloud-sdk:slim
    command: ["gcloud", "beta", "emulators", "firestore", "start", "--host-port=0.0.0.0:8080"]
    ports: ["8080:8080"]
  supabase:
    image: supabase/local-dev:latest
    env_file: supabase/.env
    ports:
      - "54321:54321"   # API
      - "54322:54322"   # DB
  nest-gateway:
    build: ../apps/nest-gateway
    depends_on: [redis, firestore]
    env_file: ../apps/nest-gateway/.env.local
    ports: ["3000:3000"]
  whisper-service:
    build:
      context: ../apps/whisper-service
      dockerfile: Dockerfile
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              capabilities: [gpu]
    env_file: ../apps/whisper-service/.env.local
    ports: ["8000:8000"]
```

> For developers without GPU, add a profile that builds CPU-only image (disable Demucs/Whisper heavy layers).

Run `docker compose up --build` to start the stack. Ensure the FastAPI container logs “model preload success” before testing.

---

## 5. NestJS Gateway Scaffold

1. **Bootstrap project**
   ```bash
   pnpm dlx @nestjs/cli new nest-gateway --package-manager=pnpm
   cd nest-gateway
   pnpm add @nestjs/config @nestjs/axios @nestjs/terminus
   pnpm add bullmq @nestjs/bullmq redis firebase-admin supabase --save
   pnpm add class-validator class-transformer zod
   pnpm add -D @types/redis @types/node jest ts-jest
   ```

2. **Module structure**
   - `app.module.ts` ⇒ imports `ConfigModule`, `LyricsModule`, `HealthModule`.
   - `lyrics/`
     - `lyrics.controller.ts`
     - `lyrics.service.ts`
     - `lyrics.queue.ts` (BullMQ worker registration)
     - `lyrics.repository.ts` (Firestore + Supabase adapter)
     - `dto/submit-lyrics.dto.ts` (class-validator + Zod schema)
   - `queues/bull.config.ts` (connection using `REDIS_URL`).
   - `auth/firebase-auth.guard.ts` (verify Firebase JWT per request).

3. **Queue setup**
   ```ts
   const lyricsQueue = new Queue(queueName, {
     connection: new Redis(redisUrl),
     defaultJobOptions: {
       attempts: 3,
       backoff: { type: 'exponential', delay: 15000 },
       removeOnComplete: true,
       removeOnFail: false,
     },
   });
   ```

4. **Worker**
   - Use `@nestjs/bullmq` to spawn processor in a dedicated module.
   - Processor flow: fetch job data → call microservice → persist results → update Firestore job doc → emit notification.

5. **Config & validation**
   - `config/configuration.ts` returns strongly typed environment values.
   - `config/validation.ts` (Zod) ensures env variables exist before boot.

6. **Health endpoints**
   - `GET /health` returning status of Redis + Firestore emulator + Supabase connectivity + microservice ping.

7. **Logging & telemetry**
   - Use `nestjs-pino` or `winston` with JSON logs. Attach `jobId`, `trackId` in MDC.
   - Stub OpenTelemetry exporter (Jaeger/OTLP) for later integration.

8. **Testing**
   - Configure Jest with `@nestjs/testing`.
   - Provide integration test stub hitting `POST /lyrics/jobs` with mocked dependencies.

---

## 6. FastAPI Microservice Scaffold

1. **Project setup**
   ```bash
   cd apps/whisper-service
   poetry init --name whisper-service --dependency fastapi --dependency uvicorn[standard]
   poetry add numpy torch librosa demucs openai-whisper python-multipart httpx
   ```

2. **Directory**
   ```
   app/
   ├── main.py
   ├── api/
   │   └── endpoints.py
   ├── core/
   │   ├── config.py
   │   ├── logging.py
   │   └── security.py
   ├── services/
   │   ├── demucs_service.py
   │   ├── whisper_service.py
   │   └── postprocessor.py
   └── models/
       └── payload.py (Pydantic schemas)
   ```

3. **Main entry** `app/main.py`
   ```python
   from fastapi import FastAPI
   from app.api.endpoints import router as api_router

   app = FastAPI(title="Mudoo AI Lyrics Service", version="0.1.0")
   app.include_router(api_router, prefix="/v1")
   ```

4. **Endpoint stub** `app/api/endpoints.py`
   ```python
   @router.post("/process-audio", response_model=LyricsPayload)
   async def process_audio(file: UploadFile):
       tmp_path = await store_temp_file(file)
       # TODO: call demucs/whisper pipeline
       payload = build_stub_payload()
       await cleanup(tmp_path)
       return payload
   ```

5. **Model schema** `app/models/payload.py`
   ```python
   class Segment(BaseModel):
       start: float
       end: float
       text: str
       confidence: float = 1.0

   class LyricsPayload(BaseModel):
       track_id: str
       text: str
       segments: List[Segment]
       generated_at: datetime
   ```

6. **Config**
   - `config.py` loads `.env` with python-dotenv.
   - Provide toggles for GPU usage, Supabase upload, etc.

7. **Dockerfile (GPU capable)**
   ```dockerfile
   FROM nvidia/cuda:12.2.0-cudnn8-runtime-ubuntu22.04
   WORKDIR /app
   RUN apt-get update && apt-get install -y ffmpeg git && rm -rf /var/lib/apt/lists/*
   COPY pyproject.toml poetry.lock ./
   RUN pip install poetry && poetry config virtualenvs.create false && poetry install --no-root
   COPY . .
   CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
   ```

8. **Testing**
   - Pytest configuration with fixture to spin FastAPI test client.
   - Provide unit tests for stub pipeline (ensures structure is correct before real AI code lands).

---

## 7. Shared Contracts & OpenAPI

- Create `packages/shared-contracts` (PNPM workspace) hosting:
  - `src/dto/lyrics-response.ts` (TypeScript interface matching API payload).
  - `schemas/lyrics-response.json` (derived via `typescript-json-schema`).
  - Export via npm package so the Flutter app’s backend client (if using Node tools) stays type-safe.
- NestJS should expose OpenAPI via `@nestjs/swagger`; generate `openapi.json` consumed by Flutter (e.g., codegen or manual models).

---

## 8. Security Hardening & Compliance

Design the backend foundation with zero-trust principles from the outset.

### 8.1 Identity & Access
- Require Firebase (or Mudoo) ID token validation on every NestJS request using `firebase-admin` with audience/issuer checks and token revocation support.
- Enforce role-based access (admin vs client) via custom claims and NestJS guards.
- For BullMQ workers, use separate service accounts with least privilege (no HTTP endpoints exposed) and authenticate microservice callbacks with HMAC signatures.

### 8.2 Network & Transport
- Mutual TLS between NestJS gateway and FastAPI microservice (use internal CA or mTLS proxy like Envoy); reject untrusted certificates.
- Expose the NestJS API only through an API gateway / WAF (Cloud Armor, AWS WAF) with rate limiting and IP reputation filtering.
- Require HTTPS everywhere; redirect HTTP to HTTPS with HSTS (`max-age=31536000; includeSubDomains`).

### 8.3 Data Protection
- Store credentials (Supabase key, Firebase private key) in secret managers (GCP Secret Manager / AWS Secrets Manager). `.env.local` files only for emulators; never commit secrets.
- Encrypt Firestore sensitive fields (hashes, lyrics metadata) with Cloud KMS or envelope encryption.
- Use Supabase RLS policies to restrict access to lyrics payloads per user/tenant; enable object versioning and automatic deletion policies.

### 8.4 Job Queue Safeguards
- Validate payload hashes and MIME types before enqueuing; reject oversized audio (>50 MB) early.
- Add BullMQ rate limits (`max = 20`, `duration = 60000`) per IP/user to mitigate flooding.
- Persist audit logs of job submissions (userId, trackId, hash) in Firestore `lyrics_audit` with tamper protection (append-only Cloud Logging sink).

### 8.5 Microservice Sandbox
- Run FastAPI containers with non-root user, read-only filesystem where possible, and seccomp profile.
- Mount temporary directories with `noexec` to prevent arbitrary code execution.
- Verify external tools (Demucs, Whisper) via checksums on build, and pin versions in Dockerfile.

### 8.6 Monitoring & Incident Response
- Emit structured security logs (JSON) including trace IDs; forward to SIEM (Chronicle, Splunk).
- Set up Prometheus alerts: high job failure rate, abnormal spike in submissions, GPU offline.
- Maintain runbook for key incidents (see `docs/runbooks/lyrics-job-failures.md`) and schedule regular chaos testing (queue overload, microservice crash).

### 8.7 Compliance & Data Retention
- Document data retention policy: delete raw audio after job completion (configurable TTL), purge jobs older than 30 days, comply with GDPR “Right to be forgotten”.
- Keep audit trails for 1 year in cold storage (BigQuery / Cloud Storage).
- Perform quarterly security reviews and penetration tests (focus on API injection, SSRF via Supabase URLs, queue flooding).

---

## 9. CI/CD Baseline

- **GitHub Actions** example workflow:
  - Job `lint_test_nest` (pnpm install, `pnpm lint`, `pnpm test`).
  - Job `lint_test_fastapi` (poetry install, `ruff check`, `pytest`).
  - Job `build_docker` (docker build both services, push to registry if `main`).
- Add pre-commit hooks (husky/lefthook) to enforce lint before commit.

---

## 10. Next Steps After Foundation

1. Implement real Demucs + Whisper logic inside the FastAPI service.
2. Build Firestore/Supabase repositories in NestJS to persist job + payload data.
3. Wire notification channel (FCM/webhook) for job completion.
4. Start integrating with the Flutter client via new providers and Hive cache (separate deliverable).

---

## 11. References & Runbooks

- Create ADR: `docs/ADRs/ADR-001-smart-lyrics-engine.md` to document architectural decisions.
- Runbook skeleton: `docs/runbooks/lyrics-job-failures.md` (how to inspect BullMQ, retry jobs, check microservice logs).

This document should guide the team through implementing the backend foundation without ambiguity, keeping the door open for the advanced AI features in subsequent iterations.
