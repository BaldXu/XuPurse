import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/domain/activity/activity_aggregator.dart';
import 'package:xupurse/domain/activity/activity_message.dart';

/// 「自动记账的无障碍权限被关」待办：消息投影与稳定指纹。
void main() {
  test('权限被关 → 投影成一条待处理待办（可去处理 / 不处理）', () {
    final messages = aggregateActivity(
      const ActivitySources(capturePermissionLostAt: 1700000000000),
    );
    final todo = messages.singleWhere(
      (m) => m.id == kAutoCapturePermissionTodoId,
    );
    expect(todo.category, ActivityCategory.pending);
    expect(todo.isPending, isTrue);
    expect(todo.type, 'autoCapturePermissionLost');
    expect(todo.title, contains('无障碍权限'));
    expect(todo.related?.type, 'autoCapturePermission');
    expect(todo.time, 1700000000000);
  });

  test('权限正常 / 用户自己关了自动记账（上游传 null）→ 不生成待办', () {
    final messages = aggregateActivity(const ActivitySources());
    expect(
      messages.where((m) => m.id == kAutoCapturePermissionTodoId),
      isEmpty,
    );
  });
}
