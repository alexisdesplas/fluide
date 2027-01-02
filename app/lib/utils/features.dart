// Les interrupteurs de l'app, dans le code seulement : aucun ne se règle à l'écran.

/// Les lieux Maison et Street, leur description et l'adaptation au lieu (E05-REQ-28). Éteint depuis le 2027-01-02 :
/// chaque séance se mène et s'enregistre à la salle, Today ne propose pas le lieu, Réglages n'a pas « My places » et
/// les badges n'ont pas Variety (E05-REQ-25 à 30). Le code, la table `places` et son `last_chosen_at` restent : rallumer
/// l'interrupteur rend l'app de la 1.19.0. Modifiable pour les tests, qui le rallument dans leur `setUp`.
bool placesEnabled = false;
