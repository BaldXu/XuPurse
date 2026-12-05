import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/data/database/app_database.dart';
import 'package:xupurse/ui/pages/home/home_bill_sections.dart';

Bill bill({
  required String id,
  required int time,
  required String type,
  required int amount,
}) => Bill(
  id: id,
  type: type,
  categoryId: 'cat-1',
  amount: amount,
  time: time,
  createdAt: time,
  updatedAt: time,
);

void main() {
  final day1 = DateTime(2026, 3, 5, 10).millisecondsSinceEpoch;
  final day1b = DateTime(2026, 3, 5, 21).millisecondsSinceEpoch;
  final day2 = DateTime(2026, 3, 4, 9).millisecondsSinceEpoch;

  test('空列表返回空分组', () {
    expect(buildHomeDaySections(const [], const {}), isEmpty);
  });

  test('按自然日分组并累计当日收支', () {
    final sections = buildHomeDaySections([
      bill(id: 'b1', time: day1, type: 'expense', amount: 1000),
      bill(id: 'b2', time: day1b, type: 'income', amount: 500),
      bill(id: 'b3', time: day2, type: 'expense', amount: 300),
    ], const {});

    expect(sections.length, 2);
    expect(sections[0].bills.length, 2);
    expect(sections[0].expense, 1000);
    expect(sections[0].income, 500);
    expect(sections[1].expense, 300);
    expect(sections[0].dayStart, DateTime(2026, 3, 5).millisecondsSinceEpoch);
    // 传入顺序即输出顺序（时间倒序由上游保证）
    expect(sections[0].bills.map((b) => b.id), ['b1', 'b2']);
  });

  test('支出按退款净额扣减，退款不计入收入', () {
    final sections = buildHomeDaySections([
      bill(id: 'b1', time: day1, type: 'expense', amount: 1000),
    ], const {'b1': 400});
    expect(sections.single.expense, 600);
    expect(sections.single.income, 0);
  });

  test('转账不计入当日收支', () {
    final sections = buildHomeDaySections([
      bill(id: 'b1', time: day1, type: 'transfer', amount: 800),
    ], const {});
    expect(sections.single.expense, 0);
    expect(sections.single.income, 0);
  });
}
