/// Priority tiers for product requirements.
enum RequirementPriority { critical, high, medium, low }

/// A formal product requirement — can be validated at runtime.
class Requirement {
  final String id;
  final String description;
  final RequirementPriority priority;
  final bool enforceable;

  const Requirement({
    required this.id,
    required this.description,
    required this.priority,
    this.enforceable = true,
  });

  bool get isCritical => priority == RequirementPriority.critical;

  @override
  String toString() => '[$id] ${priority.name.toUpperCase()} — $description';
}
