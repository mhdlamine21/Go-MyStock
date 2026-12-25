import "package:go_mystock/noyau/types/erreur_metier.dart";

sealed class Resultat<T> {
  const Resultat();

  bool get estSucces => this is Succes<T>;

  bool get estEchec => this is Echec<T>;

  T? get valeurOuNull {
    final resultat = this;
    if (resultat is Succes<T>) {
      return resultat.valeur;
    }
    return null;
  }

  ErreurMetier? get erreurOuNull {
    final resultat = this;
    if (resultat is Echec<T>) {
      return resultat.erreur;
    }
    return null;
  }

  R plier<R>({
    required R Function(T valeur) siSucces,
    required R Function(ErreurMetier erreur) siEchec,
  }) {
    final resultat = this;
    switch (resultat) {
      case Succes<T>():
        return siSucces(resultat.valeur);
      case Echec<T>():
        return siEchec(resultat.erreur);
    }
  }
}

final class Succes<T> extends Resultat<T> {
  const Succes(this.valeur);

  final T valeur;
}

final class Echec<T> extends Resultat<T> {
  const Echec(this.erreur);

  final ErreurMetier erreur;
}
