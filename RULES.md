# MUDOO — GLOBAL RULES

## CORE RULES
- never remove existing features
- never duplicate features
- only add missing functionality
- production-ready code only
- no pseudo-code in final output

## ARCHITECTURE RULES
- keep current structure if valid
- refactor only if necessary
- modular feature separation required

## PERFORMANCE RULES
- optimize memory usage
- optimize battery usage
- avoid blocking UI thread
- async operations mandatory

## PRIVACY RULES
- all AI processing local only
- no external API required
- no telemetry
- no user data upload

## INTEGRATION RULES
- Flutter ↔ Android via MethodChannel only
- no direct native bypass
- stable communication required

## MODEL RULES
- support Gemma E2B / E4B only
- enforce device compatibility check before load
- block unsupported devices automatically

## QUALITY RULES
- include tests
- include error handling
- include fallback modes
- ensure production stability