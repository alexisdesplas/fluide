// Repos ancré sur son heure de fin (AD-10) : l'écran recalcule le temps restant à chaque affichage,
// un verrouillage d'écran ne le fausse pas. Le moteur ne lit jamais l'horloge : `now` est passé.

/// Secondes restantes avant [endsAt], arrondies au-dessus ; 0 une fois l'heure passée.
int remainingSeconds(DateTime endsAt, DateTime now) {
  final ms = endsAt.difference(now).inMilliseconds;
  return ms <= 0 ? 0 : (ms + 999) ~/ 1000;
}

/// Allonge ou raccourcit le repos de [deltaSeconds] ; la fin ne passe jamais avant [now].
DateTime adjustRest(DateTime endsAt, int deltaSeconds, DateTime now) {
  final next = endsAt.add(Duration(seconds: deltaSeconds));
  return next.isBefore(now) ? now : next;
}
