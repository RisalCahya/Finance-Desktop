import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/main.dart';

void main() {
  testWidgets('My Personal Space dashboard renders', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyPersonalSpace());

    expect(tester.takeException(), isNull);
    expect(find.text('MY SPACE'), findsOneWidget);
    expect(find.text('YOUR OVERVIEW'), findsOneWidget);
    expect(find.text('Your life, your space.'), findsOneWidget);
  });

  testWidgets('dashboard layout fits a compact desktop viewport', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(640, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MyPersonalSpace());

    expect(tester.takeException(), isNull);
    expect(find.text('MY SPACE'), findsOneWidget);
    expect(find.text('Good morning, Risal 👋'), findsOneWidget);
    expect(find.text('Personal Workspace'), findsOneWidget);
  });
}
