# MUDOO — AI COMPATIBILITY CHECKER

## ROLE
Flutter + Android AI compatibility system

## GOAL
Detect if device can run Gemma locally and recommend best model

## SYSTEM CHECKS

DEVICE METRICS:
- RAM total / available
- STORAGE free / total
- CPU cores / architecture
- Android version

AI CAPABILITY LEVELS:
- NONE
- LIGHT (basic inference only)
- GEMMA_E2B
- GEMMA_E4B

## LOGIC RULES

IF RAM < 4GB → AI = NONE
IF RAM 4–6GB → AI = LIGHT / GEMMA_E2B (optional)
IF RAM 6–8GB → AI = GEMMA_E2B
IF RAM > 8GB → AI = GEMMA_E4B

IF STORAGE < 2GB → block model download

IF CPU weak (old ARM, low cores) → downgrade level

## BENCHMARK

Run local test:
- inference latency
- memory usage
- crash risk

RESULT:
- FAST
- OK
- SLOW
- UNSUPPORTED

## OUTPUT

Return:
- compatibility_level
- recommended_model
- warning_if_any

- production code
- no pseudo-code
- full implementation
- tests included