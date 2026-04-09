---
description: Workflow logging configuration
---

# Workflow Logging

## Log Location

`tools/workflows/logs/`

## Log Format

```json
{
  "timestamp": "2025-04-05T20:00:00Z",
  "workflow": "mudoo_dev_pipeline",
  "duration": "45.2s",
  "result": "success|failure|warning",
  "errors": [],
  "warnings": [],
  "metrics": {
    "files_formatted": 23,
    "issues_fixed": 5,
    "build_time": "12.3s"
  }
}
```

## Log Files

- `mudoo_dev_pipeline.log`
- `mudoo_code_health.log`
- `mudoo_engine_simulation.log`
- `mudoo_performance_guard.log`
- `mudoo_dependency_guardian.log`
- `mudoo_ai_validation.log`
- `mudoo_analytics_test.log`

## Retention

- Keep last 30 days
- Max 100MB per workflow
- Auto-cleanup older logs

## Monitoring

- Success/failure rates
- Performance trends
- Error patterns
- Resource usage

## Notes

All logs are human-readable and machine-parseable.
