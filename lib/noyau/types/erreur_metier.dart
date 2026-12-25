import "package:meta/meta.dart";

// erreur prevue par les regles metier, jamais une exception technique
@immutable
abstract class ErreurMetier {
  const ErreurMetier(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => "$code: $message";
}

final class QuantiteInvalide extends ErreurMetier {
  const QuantiteInvalide(String message) : super("quantite_invalide", message);
}

final class DateInvalide extends ErreurMetier {
  const DateInvalide(String message) : super("date_invalide", message);
}

final class MouvementInvalide extends ErreurMetier {
  const MouvementInvalide(String message) : super("mouvement_invalide", message);
}
