/// Mudoo product deployment stage.
/// Controls which infrastructure layers are active.
enum MudooStage {
  /// Active development — all experimental modules enabled.
  development,

  /// Public beta — stable features only, no monetization.
  beta,

  /// V1 production — audio experience + basic analytics.
  production,

  /// V2 — AI recommendations + Music DNA active.
  intelligencePhase,

  /// V3 — Full monetization: freemium, creator economy, ads.
  monetizationPhase,

  /// V4 — Platform economy: marketplace, public API, revenue intelligence.
  platformPhase,
}

/// Current active stage for this build.
/// Change this single value to advance the product stage.
const kMudooStage = MudooStage.production;
