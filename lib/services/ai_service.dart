import 'dart:math';

class ClassificationResult {
  final String wasteType;
  final double confidence;
  final String recommendation;

  ClassificationResult({
    required this.wasteType,
    required this.confidence,
    required this.recommendation,
  });
}

class AiService {
  final Random _random = Random();

  Future<ClassificationResult> classify({required bool isPremium}) async {
    await Future.delayed(const Duration(milliseconds: 900));

    final types = ['plastic', 'paper', 'glass', 'metal'];
    final wasteType = types[_random.nextInt(types.length)];
    final base = isPremium ? 0.85 : 0.7;
    final confidence = (base + _random.nextDouble() * (1 - base)).clamp(0.0, 0.98);

    return ClassificationResult(
      wasteType: wasteType,
      confidence: confidence,
      recommendation: _recommendationFor(wasteType),
    );
  }

  String _recommendationFor(String wasteType) {
    switch (wasteType) {
      case 'plastic':
        return 'Rinse bottles and remove caps before recycling.';
      case 'paper':
        return 'Keep paper dry and flatten boxes.';
      case 'glass':
        return 'Separate by color if required by your center.';
      case 'metal':
        return 'Empty cans fully and compress if possible.';
      default:
        return 'Sort by local rules.';
    }
  }
}
