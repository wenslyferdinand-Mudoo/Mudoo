// Barrel file for core_engine exports

// ── Events ───────────────────────────────────────────────────
export 'events/event.dart';
export 'events/event_bus.dart';
export 'events/event_types.dart';
export 'events/adapters/audio_event_bridge.dart';
export 'events/adapters/state_event_bridge.dart';
export 'events/adapters/data_event_bridge.dart';

// ── Orchestrator ─────────────────────────────────────────────
export 'orchestrator/mudoo_orchestrator.dart';
export 'orchestrator/executor.dart';
export 'orchestrator/event_bus.dart';
export 'orchestrator/scheduler.dart';

// ── Scheduler ────────────────────────────────────────────────
export 'scheduler/workflow_scheduler.dart';

// ── Resources ────────────────────────────────────────────────
export 'resources/resource_manager.dart';

// ── Registry ─────────────────────────────────────────────────
export 'registry/workflow_registry.dart';

// ── Core Workflows ───────────────────────────────────────────
export 'workflows/workflow.dart';
export 'workflows/playback_workflow.dart';
export 'workflows/analytics_workflow.dart';
export 'workflows/scan_workflow.dart';
export 'workflows/ai_playlist_workflow.dart';

// ── System Workflows ─────────────────────────────────────────
export 'workflows/incremental_scan_workflow.dart';
export 'workflows/background_maintenance_workflow.dart';
export 'workflows/performance_monitor_workflow.dart';

// ── Intelligence Workflows ───────────────────────────────────
export 'workflows/music_dna_workflow.dart';
export 'workflows/listening_prediction_workflow.dart';
export 'workflows/mood_detection_workflow.dart';
export 'workflows/self_optimization_workflow.dart';

// ── State Intelligence ───────────────────────────────────────
export 'state_intelligence/state_engine.dart';
export 'state_intelligence/state_model.dart';
export 'state_intelligence/state_analyzer.dart';
export 'state_intelligence/state_predictor.dart';
export 'state_intelligence/state_rules.dart';
export 'state_intelligence/state_memory.dart';
export 'state_intelligence/state_dispatcher.dart';

// ── Intelligence Layer ───────────────────────────────────────
export 'intelligence/prediction_engine.dart';
export 'intelligence/music_dna_engine.dart';
export 'intelligence/mood_engine.dart';

// ── Performance ──────────────────────────────────────────────
export 'performance/profiler.dart';
export 'performance/telemetry.dart';

// ── Background ───────────────────────────────────────────────
export 'background/background_manager.dart';

// ── Feature Flags ────────────────────────────────────────────
export 'feature_flags/feature_manager.dart';

// ── Health Monitoring ────────────────────────────────────────
export 'health/workflow_health_monitor.dart';

// ── Config — Version Flags & Environment Stage ────────────────
export 'config/environment_stage.dart';
export 'config/feature_flags.dart';

// ── Lifecycle — 60-Day Update Cycle ──────────────────────────
export 'lifecycle/update_scheduler.dart';
export 'lifecycle/update_report_generator.dart';

// ── Monetization — Revenue Infrastructure (DORMANT V3) ────────
export 'monetization/freemium_manager.dart';
export 'monetization/privacy_guard.dart';
export 'monetization/analytics_offline_queue.dart';
export 'monetization/sync_manager.dart';
export 'monetization/ad_intelligence.dart';
export 'monetization/creator_subscription.dart';
export 'monetization/promotion_engine.dart';
export 'monetization/monetization_engine.dart';
export 'monetization/monetization_report.dart';

// ── Specification — Models ────────────────────────────────────
export 'specification/models/constraint.dart';
export 'specification/models/requirement.dart';
export 'specification/models/performance_target.dart';
export 'specification/models/feature_spec.dart';
export 'specification/models/mudoo_spec.dart';

// ── Specification — Rules ─────────────────────────────────────
export 'specification/rules/privacy_rules.dart';
export 'specification/rules/performance_rules.dart';
export 'specification/rules/offline_rules.dart';
export 'specification/rules/architecture_rules.dart';

// ── Specification — Engines ───────────────────────────────────
export 'specification/engine/specification_engine.dart';
export 'specification/engine/requirement_engine.dart';
export 'specification/engine/validation_engine.dart';
export 'specification/engine/compliance_engine.dart';

// ── Specification — Parser ────────────────────────────────────
export 'specification/parser/spec_parser.dart';

// ── Specification — Registry ──────────────────────────────────
export 'specification/registry/specification_registry.dart';

// ── Specification — Reports ───────────────────────────────────
export 'specification/reports/spec_report_generator.dart';

// ── Specification — Integration ───────────────────────────────
export 'specification/integration/orchestrator_bridge.dart';

// ── Dev Automation (development-mode) ────────────────────────
export 'devtools/analyzer_parser.dart';
export 'devtools/dictionary_manager.dart';
export 'devtools/report_builder.dart';
export 'devtools/quickfix_engine.dart';
export 'devtools/module_analyzer.dart';
export 'devtools/architecture_enforcer.dart';
export 'devtools/code_enricher.dart';
export 'devtools/dependency_resolver.dart';
export 'devtools/best_practice_injector.dart';
export 'devtools/completion_report.dart';

// ── Guardian — Autonomous Engineering Agent ───────────────────
export 'guardian/project_scanner.dart';
export 'guardian/architecture_validator.dart';
export 'guardian/code_quality_analyzer.dart';
export 'guardian/intelligence_detector.dart';
export 'guardian/guardian_report_generator.dart';

// ── Dev Automation Workflows ──────────────────────────────────
export 'workflows/guardian_workflow.dart';
export 'workflows/monetization_workflow.dart';
export 'workflows/auto_update_workflow.dart';
export 'workflows/dev_pipeline_workflow.dart';
export 'workflows/quickfix_workflow.dart';
export 'workflows/dictionary_learning_workflow.dart';
export 'workflows/auto_apply_changes_workflow.dart';
export 'workflows/engineering_report_workflow.dart';
export 'workflows/module_completion_workflow.dart';

// ── Storage ──────────────────────────────────────────────────
export 'storage/sqlite_helper.dart';
export 'storage/prefs_manager.dart';
