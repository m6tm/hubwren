import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

/// Égalité par valeur, y compris pour les listes et objets JSON imbriqués.
@immutable
abstract class ValueObject {
  const ValueObject();

  static const _equality = DeepCollectionEquality();

  List<Object?> get props;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValueObject &&
          other.runtimeType == runtimeType &&
          _equality.equals(other.props, props);

  @override
  int get hashCode => Object.hash(runtimeType, _equality.hash(props));
}
