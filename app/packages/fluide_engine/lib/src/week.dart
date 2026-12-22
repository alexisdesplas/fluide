// Horloge de semaine (AD-5) : la semaine va du lundi 00:00 au dimanche 23:59, heure locale du téléphone.
// Le moteur reçoit la date ; il ne lit jamais l'horloge.

/// Le lundi 00:00, heure locale, de la semaine de [day].
DateTime weekStart(DateTime day) {
  final local = day.toLocal();
  // Calcul par le jour du mois, pas par une durée : un changement d'heure ne décale pas le lundi.
  return DateTime(local.year, local.month, local.day - (local.weekday - DateTime.monday));
}

/// [a] et [b] tombent-ils dans la même semaine, heure locale ?
bool isSameWeek(DateTime a, DateTime b) => weekStart(a) == weekStart(b);

/// [a] et [b] tombent-ils le même jour, heure locale ?
bool isSameDay(DateTime a, DateTime b) {
  final x = a.toLocal(), y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}
