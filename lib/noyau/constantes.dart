// constantes globales de Go MyStock

const String DEVISE_SYMBOLE = "F";
const String ESPACE_INSECABLE = " ";
const String IDENTIFIANT_SANS_LOT = "__sans_lot__";
const int POURCENTAGE_MAXIMUM = 100;
const int PLAFOND_REMISE_SANS_APPROBATION = 10;
const Duration TOLERANCE_HORLOGE = Duration(minutes: 5);
const int MAX_TENTATIVES_SYNCHRO = 3;
const int TAILLE_LOT_SYNCHRO = 50;
const int LIMITE_OPERATIONS_AFFICHEES = 100;
const int MAX_ECHECS_PIN_AVANT_VERROUILLAGE = 5;
const Duration VERROUILLAGE_PIN_INITIAL = Duration(seconds: 30);
const Duration VERROUILLAGE_PIN_MAXIMUM = Duration(minutes: 15);
const Duration DELAI_INACTIVITE_PAR_DEFAUT = Duration(minutes: 5);
const List<int> DELAIS_DE_VERROUILLAGE_PROPOSES_EN_MINUTES = [2, 5, 10, 15, 30];
const int LONGUEUR_NOM_DE_BOUTIQUE_MAXIMUM = 120;
const int LONGUEUR_PIN_MINIMUM = 4;
const int LONGUEUR_PIN_MAXIMUM = 6;
const int ITERATIONS_PBKDF2_PAR_DEFAUT = 10000;
const int LONGUEUR_SEL_OCTETS = 16;
