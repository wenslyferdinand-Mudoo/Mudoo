---
name: firebase-security
description: Audit et durcissement sécurité Firebase pour Mudoo (Auth, Firestore, Storage, API abuse protection)
---

## Objective
Sécuriser totalement backend Firebase contre accès non autorisé et abus API.

## Workflow

### 1. Authentication review
- Vérifier Email/Google/Auth providers
- Contrôler tokens expiration

### 2. Firestore rules audit
- Vérifier accès par rôle utilisateur
- Bloquer lecture publique non autorisée

### 3. Storage security
- Accès fichiers audio restreint par subscription
- Signed URLs obligatoires

### 4. API abuse protection
- Limiter read/write per user
- Détection comportement anormal

### 5. Logging & monitoring
- Activer audit logs Firebase
- Track suspicious access patterns

## Output attendu
- Rules Firebase hardened
- Réduction surface attaque
- Protection contenu premium

description: Skill agentique — Firebase Security Mudoo (rules, auth, data protection)
---
