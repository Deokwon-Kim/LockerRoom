class MockExamBadgeDef {
  final String id;
  final String name;
  final String condition;
  final String assetPath;
  final String titleTemplate; // '{team}' 치환 지원

  const MockExamBadgeDef({
    required this.id,
    required this.name,
    required this.condition,
    required this.assetPath,
    required this.titleTemplate,
  });

  String buildTitle(String teamShort) =>
      titleTemplate.replaceAll('{team}', teamShort);
}

const List<MockExamBadgeDef> kMockExamBadges = [
  MockExamBadgeDef(
    id: 'mock_first',
    name: '첫 수험표',
    condition: '모의고사 1회 응시',
    assetPath: 'assets/images/mock_badges/mock_first.png',
    titleTemplate: '2026 신입 수험생',
  ),
  MockExamBadgeDef(
    id: 'mock_five',
    name: '꾸준한 우등생',
    condition: '누적 5회 응시',
    assetPath: 'assets/images/mock_badges/mock_five.png',
    titleTemplate: '열공하는 찐팬',
  ),
  MockExamBadgeDef(
    id: 'mock_grade1',
    name: '영역 1등급',
    condition: '1등급(92점+) 달성',
    assetPath: 'assets/images/mock_badges/mock_grade1.png',
    titleTemplate: '2026 {team} 1등급',
  ),
  MockExamBadgeDef(
    id: 'mock_perfect',
    name: '만점 성덕',
    condition: '19/19 만점 달성',
    assetPath: 'assets/images/mock_badges/mock_perfect.png',
    titleTemplate: '2026 {team} 만점 성덕',
  ),
  MockExamBadgeDef(
    id: 'mock_top1',
    name: '우리 팀 수석',
    condition: '우리 팀 영역 석차 1위',
    assetPath: 'assets/images/mock_badges/mock_top1.png',
    titleTemplate: '2026 {team} 수석',
  ),
];

MockExamBadgeDef? findMockExamBadge(String id) {
  for (final b in kMockExamBadges) {
    if (b.id == id) return b;
  }
  return null;
}
