// Horloge injectée : les dépôts et ViewModels lisent l'heure par elle, les tests la fixent.
// Le moteur reçoit la date et ne lit jamais l'horloge (AD-5).

typedef Now = DateTime Function();
