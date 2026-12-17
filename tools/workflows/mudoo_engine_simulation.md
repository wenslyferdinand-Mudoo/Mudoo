---
description: Test Core Engine without UI
---

# Mudoo Engine Simulation

Purpose: Test Core Engine without UI.

## Simulation Events

- PLAY
- PAUSE
- SCAN
- DEVICE_IDLE
- LOW_BATTERY

## Verification

- [ ] Event Bus dispatch
- [ ] Scheduler reaction
- [ ] Executor launch
- [ ] Resource Manager decisions

## Integration

Uses existing Core Engine infrastructure:
- `lib/core_engine/orchestrator/`
- `lib/core_engine/events/`
- `lib/core_engine/scheduler/`

## Constraints

- Must NOT launch Flutter UI
- Must be headless
- Must be fast (< 30 seconds)

## Triggers

- After engine changes
- Before releases
- CI/CD pipeline
- Manually via IDE

## Output

🧠 Engine simulation report with event flow validation

## Notes

Leverages existing orchestrator, event bus, and scheduler components.
