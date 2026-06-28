---
name: audio-engine
description: Optimisation du moteur audio Mudoo (streaming, cache offline, latence, buffering, stabilité playback multi-plateforme)
---

## Objective
Garantir une lecture audio fluide, stable et optimisée pour streaming sécurisé et offline-first.

## Workflow

### 1. Analyse du pipeline audio
- Inspecter `just_audio` / `audio_service`
- Vérifier gestion lifecycle (pause, resume, background)

### 2. Optimisation streaming
- Réduire latence initiale playback
- Ajuster buffer size intelligent selon réseau
- Implémenter adaptive streaming

### 3. Cache offline
- Vérifier stockage local audio chunks
- Implémenter préchargement intelligent (next track prediction)

### 4. Résilience
- Gestion coupure réseau (fallback local)
- Retry exponential backoff

### 5. Performance mobile
- Optimiser CPU usage en background
- Réduire memory leaks audio sessions

## Output attendu
- Pipeline audio optimisé
- Réduction latence
- Lecture stable même réseau faible

description: Skill agentique — Audio Engine Mudoo (lecture, background, equalizer, lifecycle)
---
