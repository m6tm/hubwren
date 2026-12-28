import '../../../core/domain/value_object.dart';
import '../../../core/errors/result.dart';

enum ToolDecision { ask, alwaysAllow, block }

/// Choix de l'utilisateur pour un outil d'un serveur. Sans règle, l'app
/// demande.
final class ToolRule extends ValueObject {
  ToolRule({
    required this.serverId,
    required this.toolName,
    required this.decision,
    required this.createdAt,
    this.toolFingerprint,
    this.invalidated = false,
  }) {
    if (decision == ToolDecision.alwaysAllow && toolFingerprint == null) {
      throw ArgumentError.notNull('toolFingerprint');
    }
  }

  final String serverId;
  final String toolName;
  final ToolDecision decision;
  final DateTime createdAt;

  /// Empreinte de l'outil tel qu'il a été approuvé. Obligatoire pour « toujours
  /// autoriser » : sans elle, un outil modifié passerait inaperçu.
  final String? toolFingerprint;

  /// L'outil a changé depuis l'approbation.
  final bool invalidated;

  /// La décision à appliquer maintenant.
  ToolDecision get effectiveDecision =>
      invalidated && decision == ToolDecision.alwaysAllow
      ? ToolDecision.ask
      : decision;

  @override
  List<Object?> get props => [
    serverId,
    toolName,
    decision,
    createdAt,
    toolFingerprint,
    invalidated,
  ];
}

abstract interface class ToolRuleRepository {
  Stream<List<ToolRule>> watchAll();

  Future<Result<ToolRule?>> find(String serverId, String toolName);

  /// Remplace la règle existante du même outil.
  Future<Result<void>> save(ToolRule rule);

  Future<Result<void>> delete(String serverId, String toolName);
}
