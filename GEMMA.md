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

## LICENSE AND MODEL DISTRIBUTION

Gemma models are governed by the **Gemma Terms of Use**, not the Apache 2.0 license.
Before distributing model weights or derivatives with Mudoo, review the current terms and
ensure the required use restrictions, agreement copy, and accompanying Notice are provided.

Official terms: https://ai.google.dev/gemma/terms

Mudoo must record the exact model artifact, source URL, model version, license terms,
and a trusted SHA-256 digest before enabling model download or inference.
Never infer a model checksum from its filename or from a different quantization/build.
