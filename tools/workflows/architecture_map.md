# Mudoo Architecture Map
*Engineering Copilot — Live Architecture Document*

## System Layers

```
Flutter UI (lib/ui/, lib/widgets/)
        ↓
Riverpod State (lib/providers/)
        ↓
Event Bridge (lib/core_engine/events/)
        ↓
Mudoo Orchestrator (lib/core_engine/orchestrator/)
        ↓
Workflow Engine (lib/core_engine/workflows/)
        ↓
Scheduler + Resource Manager
(lib/core_engine/scheduler/ + lib/core_engine/resources/)
        ↓
State Intelligence Layer
(lib/core_engine/state_intelligence/)
        ↓
Local Storage (lib/core_engine/storage/ + lib/services/database_service.dart)
        ↓
AI Layer (lib/ai/) [STUB — Cascade-ready]
```

---

## Module Inventory

| Module | Path | Status | Risk |
|---|---|---|---|
| MudooOrchestrator | core_engine/orchestrator/mudoo_orchestrator.dart | ✅ Stable | Low |
| WorkflowExecutor | core_engine/orchestrator/executor.dart | ✅ Stable | Low |
| WorkflowScheduler | core_engine/scheduler/workflow_scheduler.dart | ⚠️ Drops deferred tasks | Medium |
| WorkflowRegistry | core_engine/registry/workflow_registry.dart | ✅ Stable | Low |
| EventBus | core_engine/events/event_bus.dart | ✅ Stable | Low |
| EventTypes | core_engine/events/event_types.dart | ⚠️ Missing DEVICE events | Medium |
| StateEngine | core_engine/state_intelligence/state_engine.dart | ✅ Stable | Low |
| StatePredictor | core_engine/state_intelligence/state_predictor.dart | ✅ Heuristic-based | Low |
| StateAnalyzer | core_engine/state_intelligence/state_analyzer.dart | ✅ Stable | Low |
| StateMemory | core_engine/state_intelligence/state_memory.dart | ✅ Stable | Low |
| StateDispatcher | core_engine/state_intelligence/state_dispatcher.dart | ✅ Stable | Low |
| StateRules | core_engine/state_intelligence/state_rules.dart | ✅ Stable | Low |
| PlaybackWorkflow | core_engine/workflows/playback_workflow.dart | ⚠️ Dual responsibility | Medium |
| AnalyticsWorkflow | core_engine/workflows/analytics_workflow.dart | ✅ Stable | Low |
| ScanWorkflow | core_engine/workflows/scan_workflow.dart | ✅ Stable | Low |
| AIPlaylistWorkflow | core_engine/workflows/ai_playlist_workflow.dart | 🔵 Stub | Low |
| RecommendationAI | ai/recommendation_ai.dart | 🔵 Stub | Low |
| PlaylistAI | ai/playlist_ai.dart | 🔵 Stub | Low |
| MudooAudioService | services/mudoo_audio_service.dart | ⚠️ Not emitting to EventBus | High |

---

## Detected Gaps

1. **MudooAudioService ↔ EventBus bridge missing** — Audio events not reaching Orchestrator
2. **StateEngine ↔ Orchestrator not connected** — State changes don't trigger workflows
3. **WorkflowScheduler drops deferred tasks** — No retry queue for resource-constrained scenarios
4. **Dual audio service files** — audio_service.dart, audio_service_final.dart, audio_service_new.dart, audio_player_service.dart, mudoo_audio_service.dart (5 files, 1 canonical needed)
5. **Dual recommendation service** — recommendation_service.dart + recommendation_service_final.dart
6. **EventTypes missing DEVICE events** — DEVICE_IDLE, LOW_BATTERY, BATTERY_CRITICAL not defined
7. **AI layer fully stubbed** — RecommendationAI returns empty, no connection to StatePredictor

---

## Dependency Graph

```
MudooOrchestrator
  ├── EventBus (stream source)
  ├── WorkflowScheduler
  │     └── ResourceManager
  └── WorkflowRegistry
        ├── PlaybackWorkflow → SQLiteHelper, PrefsManager
        ├── AnalyticsWorkflow
        ├── ScanWorkflow
        └── AIPlaylistWorkflow → RecommendationAI (stub)

StateEngine (ISOLATED — not connected to Orchestrator)
  ├── StateAnalyzer
  ├── StateMemory
  ├── StatePredictor
  ├── StateDispatcher
  └── StateRules

MudooAudioService (ISOLATED — not emitting to EventBus)
  └── just_audio player
```

---

## Evolution Roadmap

| Phase | Module | Priority |
|---|---|---|
| NOW | EventBus adapter for MudooAudioService | High |
| NOW | Add DEVICE events to EventTypes | High |
| NOW | Add deferred task queue to WorkflowScheduler | Medium |
| NEXT | Connect StateEngine → Orchestrator | High |
| NEXT | PlaybackEventAdapter (decouple analytics from playback) | Medium |
| NEXT | Consolidate audio service files | Medium |
| FUTURE | RecommendationAI local model | Low |
| FUTURE | Cascade AI plugin interface | Low |
