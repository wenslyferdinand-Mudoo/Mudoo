---
name: api-architecture
description: Design et optimisation des API backend Mudoo (scalabilité, sécurité, structure SaaS)
---

## Objective
Construire une architecture API scalable, propre et sécurisée pour streaming + IA + utilisateurs.

## Workflow

### 1. Analyse endpoints existants
- Auth API
- Audio streaming API
- Recommendation API

### 2. Design architecture
- REST vs GraphQL decision
- Stateless services
- Token-based auth (JWT/Firebase ID token)

### 3. Scalabilité
- Pagination systématique
- Rate limiting par user
- Caching responses (Redis-like layer si dispo)

### 4. Sécurité API
- Input validation strict
- Anti injection payload
- Role-based access control

## Output attendu
- Architecture clean SaaS-ready
- API scalable multi-million users

description: Skill agentique — API Architecture Mudoo (endpoints, contracts, versioning)
---
