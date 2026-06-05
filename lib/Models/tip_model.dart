class TipModel {
  final String id;
  final String title;
  final String shortDescription; // max 120 chars
  final String fullDescription;
  final String category; // 'Electric' | 'Water' | 'General'
  final String utilityType; // 'electric' | 'water' | 'both'

  const TipModel({
    required this.id,
    required this.title,
    required this.shortDescription,
    required this.fullDescription,
    required this.category,
    required this.utilityType,
  });
}
