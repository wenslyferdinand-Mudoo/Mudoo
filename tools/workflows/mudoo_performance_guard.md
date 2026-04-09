---
description: Prevent heavy execution during dev
---

# Mudoo Performance Guard

Purpose: Prevent heavy execution during dev.

## Logic

### Debug Mode
- Enable performance overlay
- Monitor frame rates
- Track memory usage

### Playback Active
- Warn if heavy workflows start
- Suspend non-critical background tasks
- Prioritize audio processing

## Monitoring

- CPU usage
- Memory allocation
- Frame drops
- Audio buffer underruns

## Triggers

- During development
- When playback starts
- When performance issues detected
- Manually via IDE

## Output

⚡ Performance report with optimization recommendations

## Notes

Non-intrusive monitoring only. Never interrupts user experience.
