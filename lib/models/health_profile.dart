class HealthProfile {
  const HealthProfile({
    required this.namaPanggilan,
    required this.beratBadan,
    required this.tinggiBadan,
    this.jenisKelamin,
    this.usia,
    required this.targetAirMl,
    required this.targetKaloriKcal,
    required this.targetOlahragaMenit,
    required this.targetTidurMenit,
    required this.jamTidur,
    required this.fokusPrioritas,
  });

  final String namaPanggilan;
  final double beratBadan;
  final double tinggiBadan;
  final String? jenisKelamin;
  final int? usia;
  final int targetAirMl;
  final int targetKaloriKcal;
  final int targetOlahragaMenit;
  final int targetTidurMenit;
  final String jamTidur;
  final List<String> fokusPrioritas;

  String get fokusUtama =>
      fokusPrioritas.isEmpty ? 'Perbanyak Minum Air' : fokusPrioritas.first;

  static int rekomendasiAirMl(double beratBadan) {
    final recommendation = (beratBadan * 33).round();
    return recommendation.clamp(1500, 3500);
  }

  Map<String, dynamic> toMap() {
    return {
      'namaPanggilan': namaPanggilan,
      'beratBadan': beratBadan,
      'tinggiBadan': tinggiBadan,
      'jenisKelamin': jenisKelamin,
      'usia': usia,
      'targetAirMl': targetAirMl,
      'targetKaloriKcal': targetKaloriKcal,
      'targetOlahragaMenit': targetOlahragaMenit,
      'targetTidurMenit': targetTidurMenit,
      'jamTidur': jamTidur,
      'fokusPrioritas': fokusPrioritas,
      // Disimpan juga agar data lama yang masih membaca fokusUtama tetap cocok.
      'fokusUtama': fokusUtama,
    };
  }

  factory HealthProfile.fromMap(Map<String, dynamic> map) {
    final rawPrioritas = map['fokusPrioritas'];
    final prioritas = rawPrioritas is List
        ? rawPrioritas.whereType<String>().toList()
        : <String>[];
    if (prioritas.isEmpty && map['fokusUtama'] is String) {
      prioritas.add(map['fokusUtama'] as String);
    }

    return HealthProfile(
      namaPanggilan: map['namaPanggilan'] as String? ?? '',
      beratBadan: (map['beratBadan'] as num?)?.toDouble() ?? 0,
      tinggiBadan: (map['tinggiBadan'] as num?)?.toDouble() ?? 0,
      jenisKelamin: map['jenisKelamin'] as String?,
      usia: (map['usia'] as num?)?.toInt(),
      targetAirMl: (map['targetAirMl'] as num?)?.toInt() ?? 2000,
      targetKaloriKcal: (map['targetKaloriKcal'] as num?)?.toInt() ?? 2000,
      targetOlahragaMenit: (map['targetOlahragaMenit'] as num?)?.toInt() ?? 30,
      targetTidurMenit: (map['targetTidurMenit'] as num?)?.toInt() ?? 480,
      jamTidur: map['jamTidur'] as String? ?? '22:00',
      fokusPrioritas: prioritas.isEmpty ? ['Perbanyak Minum Air'] : prioritas,
    );
  }
}
