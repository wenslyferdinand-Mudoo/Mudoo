# MUDOO — GEMMA INTEGRATION

## GOAL
Integrate Gemma 4 (Apache 2.0) for local AI features in Mudoo

## PRINCIPLE
- fully local inference
- no backend required
- optional model download
- privacy-first

## ARCHITECTURE

Flutter UI
↓
MethodChannel
↓
Android Service (Kotlin)
↓
Gemma Runtime (LiteRT / AI Edge)
↓
Response → Flutter

## MODEL MANAGEMENT

Features:
- download model on demand
- pause / resume download
- checksum verification (SHA-256)
- delete model
- reinstall model
- storage tracking

MODEL STORAGE PATH:
android/app/src/main/assets/models/

## SUPPORTED MODELS

- Gemma E2B quantifié (recommended mobile)
- Gemma E4B quantifié (high-end devices)

## FUNCTION CALLING

Gemma outputs JSON actions:

Example:
{
  "action": "play_music",
  "filter": "favorites"
}

Mudoo executes action internally.

## FEATURES ENABLED

- smart recommendations
- semantic search
- playlist generation
- music assistant
- auto classification

## PERFORMANCE

- quantized models preferred
- optimize for latency < 3s
- fallback if overload detected

## CURRENT IMPLEMENTATION STATUS — MODEL IDENTITY NOT YET VERIFIED

The product vision names **Gemma 4 E2B/E4B**, but the current Kotlin enum still points to
these provisional filenames:

- `gemma-2b-it-q4_k_m.task`
- `gemma-4b-it-q4_k_m.task`

These names do not establish that the files are Gemma 4 E2B/E4B. The exact model artifacts,
their source URLs, formats, versions, licenses and SHA-256 digests have not yet been
identified and verified. Do not publish, download or load a model based only on these
filenames.

Until the exact model artifacts are approved:
- SHA-256 values remain unset and model download/load must fail closed.
- No checksum may be guessed or copied from a different quantization or format.
- The extension `.task` alone is not proof that an artifact is compatible with the
  selected MediaPipe runtime.

## RUNTIME SUPPORT STATUS

The Android implementation currently references MediaPipe Tasks GenAI. Google has stated
that the MediaPipe LLM Inference API is in maintenance-only mode and recommends LiteRT-LM
for continued support and future improvements.

This is an architectural risk, not authorization to replace the current runtime. Mudoo
must continue to use local inference. A separate compatibility proof-of-concept should
compare MediaPipe and LiteRT-LM against the exact approved Gemma artifact, including
Android 10 / Galaxy S9+ compatibility, Java/Gradle requirements, memory, latency, offline
behavior and fallback.

Official upstream status:
https://github.com/google-ai-edge/mediapipe/issues/5740
https://github.com/google-ai-edge/mediapipe/issues/6161
