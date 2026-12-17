/// Action the engine takes when a rule fails.
enum RuleAction {
  none, // no intervention — log only
  warn, // log warning, continue
  suspend, // suspend the offending workflow
  block, // hard block — refuse execution
}

/// Result returned by every executable rule.
class RuleResult {
  final bool passed;
  final RuleAction action;
  final String? violation;
  final String? suggestion;

  const RuleResult.pass()
    : passed = true,
      action = RuleAction.none,
      violation = null,
      suggestion = null;

  const RuleResult.warn(String message, {String? fix})
    : passed = false,
      action = RuleAction.warn,
      violation = message,
      suggestion = fix;

  const RuleResult.suspend(String message, {String? fix})
    : passed = false,
      action = RuleAction.suspend,
      violation = message,
      suggestion = fix;

  const RuleResult.block(String message, {String? fix})
    : passed = false,
      action = RuleAction.block,
      violation = message,
      suggestion = fix;

  bool get requiresAction => action != RuleAction.none;

  @override
  String toString() =>
      passed ? 'PASS' : '[${action.name.toUpperCase()}] $violation';
}

/// A product-level constraint enforced at runtime.
class Constraint {
  final String id;
  final String description;
  final RuleAction defaultAction;
  final bool active;

  const Constraint({
    required this.id,
    required this.description,
    this.defaultAction = RuleAction.warn,
    this.active = true,
  });
}
