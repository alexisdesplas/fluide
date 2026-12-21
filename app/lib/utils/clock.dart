// Heure du téléphone, injectée : le moteur reçoit la date et ne lit jamais l'horloge (AD-5), et les tests la fixent.

typedef Clock = DateTime Function();

DateTime systemClock() => DateTime.now();
