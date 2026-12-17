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

Google publishes **Gemma 4 under the Apache 2.0 license**. This applies to the Gemma 4
family (including E2B and E4B); do not confuse it with earlier Gemma generations, which
have their own Gemma Terms of Use.

Official Google references:
- https://blog.google/innovation-and-ai/technology/developers-tools/gemma-4/
- https://developers.googleblog.com/bring-state-of-the-art-agentic-skills-to-the-edge-with-gemma-4/

Before redistributing model weights or derivatives, include the applicable Apache 2.0
license and preserve required copyright and notice information. Verify the license of
the exact model artifact and any third-party quantization separately.

Mudoo must record the exact model artifact, source URL, model version, license,
and a trusted SHA-256 digest before enabling model download or inference.
Never infer a model checksum from its filename or from a different quantization/build.
