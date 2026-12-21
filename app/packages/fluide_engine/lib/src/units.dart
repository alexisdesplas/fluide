// Unités de charge. Les charges sont stockées en kg ; machines et poulies s'affichent en lbs, comme sur la pile.

/// Une livre, en kg.
const double kgPerLb = 0.45359237;

/// Charge en kg lue sur une pile en lbs, arrondie au dixième (comme la PWA).
double lbsToKg(num lbs) => (lbs * kgPerLb * 10).round() / 10;

/// Valeur de la pile en lbs pour une charge stockée en kg, arrondie à la livre.
int kgToLbs(num kg) => (kg / kgPerLb).round();
