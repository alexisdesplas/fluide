// Une base d'essai par schéma, telle qu'un téléphone l'a, avec des données : la migration et la restauration d'une
// sauvegarde s'essaient sur chacune (E01-REQ-27.1). Quand le schéma change, sa base s'ajoute ici, avec son schéma relevé
// sur sqlite_master ; celles des schémas déjà publiés ne changent plus. `migration_test.dart` échoue si un numéro manque.

import 'schema_v1.dart';
import 'schema_v10.dart';
import 'schema_v11.dart';
import 'schema_v12.dart';
import 'schema_v13.dart';
import 'schema_v14.dart';
import 'schema_v15.dart';
import 'schema_v16.dart';
import 'schema_v2.dart';
import 'schema_v3.dart';
import 'schema_v4.dart';
import 'schema_v5.dart';
import 'schema_v6.dart';
import 'schema_v7.dart';
import 'schema_v8.dart';
import 'schema_v9.dart';

/// Remplit la base sqlite3 brute que drift passe à `setup`, avant ses propres migrations.
typedef SchemaSeed = void Function(dynamic raw);

/// Numéro de schéma → base d'essai.
const schemaSeeds = <int, SchemaSeed>{
  1: _seedV1,
  2: _seedV2,
  3: _seedV3,
  4: _seedV4,
  5: _seedV5,
  6: _seedV6,
  7: _seedV7,
  8: seedV8,
  9: _seedV9,
  10: seedV10,
  11: seedV11,
  12: seedV12,
  13: seedV13,
  14: seedV14,
  15: seedV15,
  16: seedV16,
};

/// [raw] : la base sqlite3 brute que drift passe à `setup`, avant ses propres migrations.
void _seedV1(dynamic raw) {
  for (final statement in schemaV1) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg) VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, 2000)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format) "
    "VALUES ('e1', 's1', 0, 'traction', 'series')",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  raw.execute('PRAGMA user_version = 1');
}

/// Une base v2 : une séance terminée et une séance en cours, copiées de la séance type.
void _seedV2(dynamic raw) {
  for (final statement in schemaV2) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, reference_rpe) VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 8)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, NULL)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, planned_sets, reps_min, reps_max, "
    "rest_seconds, planned_weight_kg) VALUES ('e1', 's1', 0, 'traction', 'series', 3, 6, 10, 120, 10)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  raw.execute("INSERT INTO active_workouts VALUES (1, 's1', 'e1', NULL, NULL)");
  raw.execute('PRAGMA user_version = 2');
}

/// Une base v3 : une séance en cours avec un remplaçant gardé, copiée de la séance type.
void _seedV3(dynamic raw) {
  for (final statement in schemaV3) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, reference_rpe) VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 8)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, NULL)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, planned_sets, reps_min, reps_max, "
    "rest_seconds, planned_weight_kg, template_item_id, swapped_from_exercise_id, swap_reason, is_kept_in_template) "
    "VALUES ('e1', 's1', 0, 'traction-en-supination', 'series', 3, 6, 10, 120, 10, 'i1', 'traction', 'preferred', 1)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  raw.execute("INSERT INTO active_workouts VALUES (1, 's1', 'e1', NULL, NULL)");
  raw.execute('PRAGMA user_version = 3');
}

/// Une base v4 créée par main (E03) : un programme, une séance terminée, des reps pour la prochaine fois.
void _seedV4(dynamic raw) {
  for (final statement in schemaV4) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO week_settings VALUES (1, 4, 75)");
  raw.execute("INSERT INTO muscle_settings VALUES ('back', 'progress', 16, 'hypertrophy', NULL)");
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute("INSERT INTO program_week_days VALUES ('prog', 0, 't1')");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, reference_rpe, reference_reps) "
    "VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 8, 9)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, 2000)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, planned_sets, reps_min, reps_max, "
    "rest_seconds, planned_weight_kg, template_item_id, planned_reps) "
    "VALUES ('e1', 's1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 'i1', 8)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  raw.execute('PRAGMA user_version = 4');
}

/// Une base v5 créée par main (E08) : un exercice réglé (favori, poulie), un profil, une semaine prévue, un programme,
/// une séance en cours.
void _seedV5(dynamic raw) {
  for (final statement in schemaV5) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute(
    "INSERT INTO exercise_settings (exercise_id, preference, is_absent_at_gym, pulley_ratio, stack_from_lbs, "
    "stack_step_lbs, equipment) VALUES ('traction', 'favorite', 0, 0.5, 80, 15, NULL)",
  );
  raw.execute(
    "INSERT INTO profiles (id, global_goal, physique_target, updated_at) VALUES (1, 'muscle_gain', 'gymnast', 3000)",
  );
  raw.execute("INSERT INTO planned_weeks (week_start, planned_sessions) VALUES ('2026-12-21', 4)");
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, reference_rpe, reference_reps) "
    "VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 8, 9)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, NULL)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, planned_sets, reps_min, reps_max, "
    "rest_seconds, planned_weight_kg, template_item_id, planned_reps) "
    "VALUES ('e1', 's1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 'i1', 9)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  raw.execute("INSERT INTO active_workouts VALUES (1, 's1', 'e1', NULL, NULL)");
  raw.execute('PRAGMA user_version = 5');
}

/// Une base v6 créée par main (story 3.3) : un mouvement à faire progresser, une séance en cours en Tabata, avec un
/// round noté et un repos lancé.
void _seedV6(dynamic raw) {
  for (final statement in schemaV6) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute(
    "INSERT INTO exercise_settings (exercise_id, preference, is_absent_at_gym, pulley_ratio, stack_from_lbs, "
    "stack_step_lbs, equipment, focused_at) VALUES ('traction', 'favorite', 0, NULL, NULL, NULL, NULL, 2000)",
  );
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, rounds, work_seconds, off_seconds, reference_reps) "
    "VALUES ('i1', 't1', 0, 'traction', 'tabata', NULL, 10, 10, NULL, 0, 8, 20, 10, 10)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, NULL)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, reps_min, reps_max, "
    "planned_weight_kg, rounds, work_seconds, off_seconds, template_item_id, planned_reps) "
    "VALUES ('e1', 's1', 0, 'traction', 'tabata', 10, 10, 0, 8, 20, 10, 'i1', 10)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 0, NULL, 10, NULL)");
  raw.execute("INSERT INTO active_workouts VALUES (1, 's1', 'e1', 5000, 90)");
  raw.execute('PRAGMA user_version = 6');
}

/// Une base v7 : deux semaines prévues, jamais mesurées, et une séance en cours avec un chrono.
void _seedV7(dynamic raw) {
  for (final statement in schemaV7) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO planned_weeks VALUES ('2026-12-14', 4)");
  raw.execute("INSERT INTO planned_weeks VALUES ('2026-12-21', 3)");
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', NULL, 'Full body A', 'p1', 1000, NULL)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, rounds) "
    "VALUES ('e1', 's1', 0, 'traction', 'tabata', 8)",
  );
  raw.execute("INSERT INTO active_workouts VALUES (1, 's1', 'e1', NULL, NULL, 'e1', 9000, 5, 10)");
  raw.execute('PRAGMA user_version = 7');
}

/// Une base v8 : des données de la PWA, jamais regénérées. Le programme garde sa date de la PWA et le profil est arrivé
/// plus tard ; une semaine est mesurée, une séance terminée, une explication vue.
void seedV8(dynamic raw) {
  for (final statement in schemaV8) {
    raw.execute(statement);
  }
  _fillV8(raw);
  raw.execute('PRAGMA user_version = 8');
}

void _fillV8(dynamic raw) {
  raw.execute('''INSERT INTO places (id, kind, equipment_families, dumbbells_kg, kettlebells_kg, barbell_max_kg, extras)
      VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO week_settings VALUES (1, 4, 75)");
  raw.execute("INSERT INTO muscle_settings VALUES ('shoulders', 'weak_point', 14, 'hypertrophy', NULL)");
  raw.execute("INSERT INTO muscle_settings VALUES ('back', 'maintain', 10, 'strength', NULL)");
  raw.execute(
    "INSERT INTO profiles (id, global_goal, physique_target, updated_at) VALUES (1, 'muscle_gain', 'gymnast', 3000)",
  );
  raw.execute("INSERT INTO programs VALUES ('prog', 'Haut / Bas', 1, 500)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Haut A', 0)");
  raw.execute("INSERT INTO program_week_days VALUES ('prog', 0, 't1')");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, reference_rpe, reference_reps) "
    "VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 8, 9)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Haut A', 'p1', 1000, 2000)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, planned_sets, reps_min, reps_max, "
    "rest_seconds, planned_weight_kg, template_item_id, planned_reps) "
    "VALUES ('e1', 's1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 'i1', 8)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  // Colonnes nommées : la v13 en ajoute deux à la fin, la ligne reste la même.
  raw.execute(
    "INSERT INTO planned_weeks (week_start, planned_sessions, fluide_goal, is_complete, is_assumed) "
    "VALUES ('2026-12-14', 4, 0.75, 0, 1)",
  );
  raw.execute("INSERT INTO seen_explanations VALUES ('session_proposal', 4000)");
}

/// La même base v8, regénérée par Fluide : `adoptProgram` a écrit le même instant dans le nouveau programme et le
/// profil, gardé l'ancien programme inactif, et changé les cibles.
void seedV8Regenerated(dynamic raw) {
  seedV8(raw);
  raw.execute('UPDATE programs SET is_active = 0');
  raw.execute("INSERT INTO programs VALUES ('prog2', 'Full body', 1, 5000)");
  raw.execute('UPDATE profiles SET updated_at = 5000');
  raw.execute("UPDATE muscle_settings SET target_sets = 16 WHERE muscle = 'shoulders'");
}

/// Une base v8 sans la PWA : le premier programme vient de Fluide.
void seedV8WithoutPwa(dynamic raw) {
  seedV8(raw);
  raw.execute('UPDATE programs SET created_at = 5000');
  raw.execute('UPDATE profiles SET updated_at = 5000');
}

/// Une base v8 sans programme actif : aucun programme de la PWA d'où tenir des cibles d'origine.
void seedV8WithoutProgram(dynamic raw) {
  seedV8(raw);
  raw.execute('UPDATE programs SET is_active = 0');
}

/// Une base v9 : les données de la v8, regénérées ensuite. Les cibles d'origine de la PWA ne sont plus celles en usage.
void _seedV9(dynamic raw) {
  for (final statement in schemaV9) {
    raw.execute(statement);
  }
  _fillV9(raw);
  raw.execute('PRAGMA user_version = 9');
}

void _fillV9(dynamic raw) {
  _fillV8(raw);
  raw.execute("INSERT INTO original_muscle_targets VALUES ('shoulders', 14)");
  raw.execute("INSERT INTO original_muscle_targets VALUES ('back', 10)");
  raw.execute('UPDATE programs SET is_active = 0');
  raw.execute("INSERT INTO programs VALUES ('prog2', 'Full body', 1, 5000)");
  raw.execute('UPDATE profiles SET updated_at = 5000');
  raw.execute("UPDATE muscle_settings SET target_sets = 16 WHERE muscle = 'shoulders'");
}

/// Une base v10 : les données de la v9, un bloc commencé le 7 décembre 2026, son deload avancé à la semaine du 21, et
/// une séance de deload terminée.
void seedV10(dynamic raw) {
  for (final statement in schemaV10) {
    raw.execute(statement);
  }
  _fillV10(raw);
  raw.execute('PRAGMA user_version = 10');
}

void _fillV10(dynamic raw) {
  _fillV9(raw);
  raw.execute("INSERT INTO blocks VALUES ('2026-12-07', '2026-12-21')");
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at, is_deload) "
    "VALUES ('s2', 't1', 'Haut A', 'p1', 3000, 4000, 1)",
  );
}

/// Une base v11 : les données de la v9 et un bloc, une maison choisie en dernier, et une séance faite chez soi avec un
/// exercice changé par le lieu puis un autre remplacé à la main.
void seedV11(dynamic raw) {
  for (final statement in schemaV11) {
    raw.execute(statement);
  }
  _fillV11(raw);
  raw.execute('PRAGMA user_version = 11');
}

void _fillV11(dynamic raw) {
  _fillV9(raw);
  raw.execute("INSERT INTO blocks VALUES ('2026-12-07', '2026-12-21')");
  raw.execute(
    '''INSERT INTO places VALUES ('p2', 'home', '["dumbbell","bodyweight"]', '[5.0]', NULL, NULL, '["chair"]', 6000)''',
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s2', 't1', 'Haut A', 'p2', 6000, 7000)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, swapped_from_exercise_id, "
    "template_item_id, swap_reason, is_replaced_by_hand) "
    "VALUES ('e2', 's2', 0, 'pompe', 'series', 'traction', 'i1', 'place', 0)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, swapped_from_exercise_id, "
    "swap_reason, is_replaced_by_hand) VALUES ('e3', 's2', 1, 'crunch', 'series', 'traction', 'machine_taken', 1)",
  );
}

/// Une base v12 : les données de la v11, le bilan de son bloc ouvert, et un ajustement accepté qui attend lundi.
void seedV12(dynamic raw) {
  for (final statement in schemaV12) {
    raw.execute(statement);
  }
  _fillV11(raw);
  raw.execute("INSERT INTO block_reviews VALUES ('2026-12-07', 6000)");
  raw.execute(
    "INSERT INTO block_adjustments VALUES ('2026-12-07', 'i1', 'traction', 'back', 3, 5, 1, '2026-12-28', NULL, NULL)",
  );
  raw.execute('PRAGMA user_version = 12');
}

/// Une base v13 : les données de la v12, et une séance lancée avec le schéma 13, son programme et le matériel de son
/// exercice copiés, dans une semaine mesurée en séries.
void seedV13(dynamic raw) {
  for (final statement in schemaV13) {
    raw.execute(statement);
  }
  _fillV11(raw);
  raw.execute("INSERT INTO block_reviews VALUES ('2026-12-07', 6000)");
  raw.execute(
    "INSERT INTO block_adjustments VALUES ('2026-12-07', 'i1', 'traction', 'back', 3, 5, 1, '2026-12-28', NULL, NULL)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at, program_id) "
    "VALUES ('s3', 't1', 'Haut A', 'p1', 8000, 9000, 'prog')",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, template_item_id, equipment) "
    "VALUES ('e4', 's3', 0, 'traction', 'series', 'i1', 'machine')",
  );
  raw.execute("INSERT INTO sets VALUES ('x4', 'e4', 0, 20, NULL, 10, NULL)");
  raw.execute(
    "INSERT INTO planned_weeks (week_start, planned_sessions, fluide_goal, is_complete, goal_done_sets, "
    "goal_target_sets) VALUES ('2026-12-21', 3, 0.5595238095238095, 0, 47, 84)",
  );
  raw.execute('PRAGMA user_version = 13');
}

/// Une base v14 : les données de la v13, une semaine parfaite et une semaine pas encore mesurée.
void seedV14(dynamic raw) {
  for (final statement in schemaV14) {
    raw.execute(statement);
  }
  _fillV11(raw);
  raw.execute("INSERT INTO block_reviews VALUES ('2026-12-07', 6000)");
  raw.execute(
    "INSERT INTO block_adjustments VALUES ('2026-12-07', 'i1', 'traction', 'back', 3, 5, 1, '2026-12-28', NULL, NULL)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at, program_id) "
    "VALUES ('s3', 't1', 'Haut A', 'p1', 8000, 9000, 'prog')",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, template_item_id, equipment) "
    "VALUES ('e4', 's3', 0, 'traction', 'series', 'i1', 'machine')",
  );
  raw.execute("INSERT INTO sets VALUES ('x4', 'e4', 0, 20, NULL, 10, NULL)");
  raw.execute(
    "INSERT INTO planned_weeks (week_start, planned_sessions, fluide_goal, is_complete, goal_done_sets, "
    "goal_target_sets, is_perfect) VALUES ('2026-12-21', 3, 0.9024390243902439, 1, 74, 82, 1)",
  );
  raw.execute("INSERT INTO planned_weeks (week_start, planned_sessions) VALUES ('2026-12-28', 3)");
  raw.execute("UPDATE planned_weeks SET is_perfect = 0 WHERE week_start = '2026-12-14'");
  raw.execute("INSERT INTO seen_explanations VALUES ('history_in', 9000)");
  raw.execute('PRAGMA user_version = 14');
}

/// Une base v15 : les données de la v14, et l'élément de séance type dont la charge de référence a été écrite par la fin
/// de la séance s3.
void seedV15(dynamic raw) {
  for (final statement in schemaV15) {
    raw.execute(statement);
  }
  _fillV15(raw);
  raw.execute('PRAGMA user_version = 15');
}

/// Les données de la v15, sur un schéma 15 ou plus.
void _fillV15(dynamic raw) {
  _fillV11(raw);
  raw.execute("INSERT INTO block_reviews VALUES ('2026-12-07', 6000)");
  raw.execute(
    "INSERT INTO block_adjustments VALUES ('2026-12-07', 'i1', 'traction', 'back', 3, 5, 1, '2026-12-28', NULL, NULL)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at, program_id) "
    "VALUES ('s3', 't1', 'Haut A', 'p1', 8000, 9000, 'prog')",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, template_item_id, equipment) "
    "VALUES ('e4', 's3', 0, 'traction', 'series', 'i1', 'machine')",
  );
  raw.execute("INSERT INTO sets VALUES ('x4', 'e4', 0, 20, NULL, 10, NULL)");
  raw.execute(
    "UPDATE template_items SET reference_weight_kg = 22.5, reference_session_id = 's3', "
    "previous_reference_weight_kg = 20, previous_reference_reps = 10, previous_reference_rpe = 8 WHERE id = 'i1'",
  );
  raw.execute(
    "INSERT INTO planned_weeks (week_start, planned_sessions, fluide_goal, is_complete, goal_done_sets, "
    "goal_target_sets, is_perfect) VALUES ('2026-12-21', 3, 0.9024390243902439, 1, 74, 82, 1)",
  );
  raw.execute("INSERT INTO seen_explanations VALUES ('history_in', 9000)");
}

/// Une base v16 : les données de la v15, le décompte des badges commencé le 21/12, la mesure des badges de cette
/// semaine, le maintien du bloc du 07/12 et un niveau annoncé.
void seedV16(dynamic raw) {
  for (final statement in schemaV16) {
    raw.execute(statement);
  }
  _fillV15(raw);
  raw.execute(
    "UPDATE planned_weeks SET weak_spot_reached = 1, physique_in_band = 'back,legs' WHERE week_start = '2026-12-21'",
  );
  raw.execute("INSERT INTO badge_settings VALUES (1, '2026-12-21')");
  raw.execute("INSERT INTO badge_announcements VALUES ('workouts', 1, 9500)");
  raw.execute("INSERT INTO block_results VALUES ('2026-12-07', 1, 9500)");
  raw.execute('PRAGMA user_version = 16');
}
