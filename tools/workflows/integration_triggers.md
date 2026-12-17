---
description: Safe integration triggers for workflows
---

# Integration Triggers

## Manual Triggers

All workflows can be triggered manually via:
- IDE command palette
- Terminal commands
- VS Code tasks

## Automated Triggers

### After Analysis
- `mudoo_dev_pipeline`
- `mudoo_code_health`

### After Refactor
- `mudoo_dev_pipeline`
- `mudoo_code_health`

### After Code Generation
- `mudoo_dev_pipeline`
- `mudoo_code_health`

## Safety Rules

- Never auto-run destructive commands
- Always require confirmation for major changes
- Log all workflow executions
- Preserve existing functionality

## IDE Integration

Workflows can be integrated into:
- VS Code tasks
- IntelliJ Run Configurations
- Flutter DevTools extensions
- Git hooks (pre-commit, pre-push)

## Commands

```bash
# Manual execution
flutter run tools/workflows/run_workflow.dart mudoo_dev_pipeline
flutter run tools/workflows/run_workflow.dart mudoo_code_health

# Batch execution
flutter run tools/workflows/run_workflow.dart --all
```

## Notes

All triggers are non-destructive and idempotent.
