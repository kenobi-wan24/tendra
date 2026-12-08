import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/ui/core/ui/exam_tree.dart';

import '../../helpers/pump_component.dart';

/// The tree only draws the numbers it is given.
void main() {
  test('draws one branch per topic, at most six', () {
    expect(const ExamTree(topicCount: 0).branchesDrawn, 0);
    expect(const ExamTree(topicCount: 4).branchesDrawn, 4);
    expect(const ExamTree(topicCount: 9).branchesDrawn, ExamTree.maxBranches);
  });

  test('draws every leaf that fits on the drawn branches', () {
    expect(const ExamTree(topicCount: 3, leaves: 5).leavesDrawn, 5);
    // Three branches have 12 spots.
    expect(const ExamTree(topicCount: 3, leaves: 40).leavesDrawn, 12);
    // No branches, nowhere to grow.
    expect(const ExamTree(topicCount: 0, leaves: 3).leavesDrawn, 0);
  });

  testWidgets('paints without errors, bare or full', (tester) async {
    await pumpComponent(tester, const ExamTree(topicCount: 3));
    expect(tester.takeException(), isNull);
    await pumpComponent(
      tester,
      const ExamTree(topicCount: 6, leaves: 24, leavesToday: 4),
    );
    expect(tester.takeException(), isNull);
  });
}
