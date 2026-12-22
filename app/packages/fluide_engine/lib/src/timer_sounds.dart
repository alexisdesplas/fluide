// Sons d'une fin de chrono (E02-REQ-54 à 57, AD-10) : un clic par seconde avant chaque fin, puis son son. Tout part de
// l'heure de fin. Le moteur ne lit jamais l'horloge : `now` est passé.

/// Clics avant une fin, un par seconde. Les fichiers `countdown_*.wav` en contiennent autant (un test le vérifie).
const countdownClicks = 5;

/// Avance des clics sur la fin : une notification avec clics part à ce moment-là.
const countdownLead = Duration(seconds: countdownClicks);

/// Place laissée au son de la fin précédente avant un clic ou une notification ; le son de changement de phase ne dure
/// pas plus (un test le vérifie).
const previousSoundMargin = Duration(milliseconds: 500);

/// Le temps qu'il faut au moins pour programmer une notification avant son heure.
const schedulingMargin = Duration(milliseconds: 500);

/// Les clics avant [end], dans l'ordre. Une phase plus courte que [countdownLead] ne garde que ceux qui suivent
/// [previousEnd] : ils ne couvrent pas son son.
List<DateTime> clickTimes(DateTime end, {DateTime? previousEnd}) => [
  for (var seconds = countdownClicks; seconds >= 1; seconds--)
    if (end.subtract(Duration(seconds: seconds)) case final at when _clears(at, previousEnd)) at,
];

/// Départ et contenu de la notification d'une fin.
class EndNotification {
  const EndNotification({required this.at, required this.withCountdown});
  final DateTime at;

  /// Les clics puis le son ; sinon le son seul.
  final bool withCountdown;
}

/// La notification de [end], vue de [now] : [countdownLead] avant la fin, avec les clics, s'il reste le temps de la
/// programmer et que le son de [previousEnd] est fini ; sinon à la fin, le son seul. null : la fin est passée.
EndNotification? endNotification(DateTime end, DateTime now, {DateTime? previousEnd}) {
  if (!end.isAfter(now)) return null;
  final start = end.subtract(countdownLead);
  final withCountdown = start.isAfter(now.add(schedulingMargin)) && _clears(start, previousEnd);
  return EndNotification(at: withCountdown ? start : end, withCountdown: withCountdown);
}

bool _clears(DateTime at, DateTime? previousEnd) =>
    previousEnd == null || at.isAfter(previousEnd.add(previousSoundMargin));
