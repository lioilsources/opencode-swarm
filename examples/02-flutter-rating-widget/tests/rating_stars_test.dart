import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_demo/rating_stars.dart';

Widget host(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

int filled(WidgetTester tester) => tester.widgetList<Icon>(find.byIcon(Icons.star)).length;
int empty(WidgetTester tester) => tester.widgetList<Icon>(find.byIcon(Icons.star_border)).length;

void main() {
  testWidgets('renders max stars with value filled', (tester) async {
    await tester.pumpWidget(host(const RatingStars(value: 3)));
    expect(find.byKey(const Key('star-1')), findsOneWidget);
    expect(find.byKey(const Key('star-5')), findsOneWidget);
    expect(find.byKey(const Key('star-6')), findsNothing);
    expect(filled(tester), 3);
    expect(empty(tester), 2);
  });

  testWidgets('custom max and clamping', (tester) async {
    await tester.pumpWidget(host(const RatingStars(value: 9, max: 3)));
    expect(filled(tester), 3);
    expect(empty(tester), 0);
    await tester.pumpWidget(host(const RatingStars(value: -2, max: 4)));
    expect(filled(tester), 0);
    expect(empty(tester), 4);
  });

  testWidgets('tap reports value, tapping current value clears', (tester) async {
    final calls = <int>[];
    await tester.pumpWidget(host(RatingStars(value: 2, onChanged: calls.add)));
    await tester.tap(find.byKey(const Key('star-4')));
    await tester.tap(find.byKey(const Key('star-2')));
    await tester.pump();
    expect(calls, [4, 0]);
  });

  testWidgets('stateful demo updates', (tester) async {
    var value = 0;
    await tester.pumpWidget(host(StatefulBuilder(
      builder: (context, setState) => RatingStars(value: value, onChanged: (v) => setState(() => value = v)),
    )));
    await tester.tap(find.byKey(const Key('star-5')));
    await tester.pump();
    expect(filled(tester), 5);
    await tester.tap(find.byKey(const Key('star-5')));
    await tester.pump();
    expect(filled(tester), 0);
  });

  testWidgets('read-only ignores taps', (tester) async {
    await tester.pumpWidget(host(const RatingStars(value: 1)));
    await tester.tap(find.byKey(const Key('star-3')), warnIfMissed: false);
    await tester.pump();
    expect(filled(tester), 1);
  });

  testWidgets('semantics label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(const RatingStars(value: 4)));
    expect(find.bySemanticsLabel('Rating: 4 of 5'), findsOneWidget);
    handle.dispose();
  });
}
