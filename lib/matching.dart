Set<String> normalizeSkills(Iterable<dynamic> values) => values
    .map((v) => v.toString().trim().toLowerCase())
    .where((v) => v.isNotEmpty)
    .toSet();

class CareerMatch {
  final int? score;
  final List<String> matched, missing;
  const CareerMatch(this.score, this.matched, this.missing);
}

// Candidate-side advisory score, not a hiring probability or an employer ranking.
CareerMatch matchJob(Map<String, dynamic> profile, Map<String, dynamic> job) {
  final required = normalizeSkills((job['required_skills'] as List?) ?? []);
  final possessed = normalizeSkills((profile['skills'] as List?) ?? []);
  final matched = required.intersection(possessed).toList()..sort();
  final missing = required.difference(possessed).toList()..sort();
  double earned = 0, possible = 0;
  if (required.isNotEmpty) {
    earned += 70 * matched.length / required.length;
    possible += 70;
  }
  const levels = ['entry', 'junior', 'mid', 'senior'];
  final actual = levels.indexOf('${profile['experience_level']}');
  final target = levels.indexOf('${job['experience_level']}');
  if (actual >= 0 && target >= 0) {
    possible += 15;
    if (actual >= target) earned += 15;
  }
  final pref = '${profile['work_preference'] ?? 'any'}';
  final mode = '${job['work_mode'] ?? ''}';
  if (pref != 'any' && mode.isNotEmpty) {
    possible += 10;
    if (pref == mode) earned += 10;
  }
  final loc = '${profile['location'] ?? ''}'.trim().toLowerCase();
  final jobLoc = '${job['location'] ?? ''}'.trim().toLowerCase();
  if (mode != 'remote' && loc.isNotEmpty && jobLoc.isNotEmpty) {
    possible += 5;
    if (loc == jobLoc) earned += 5;
  }
  return CareerMatch(possible == 0 ? null : (earned / possible * 100).round(), matched, missing);
}
