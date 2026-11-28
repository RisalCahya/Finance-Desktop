import 'package:flutter_test/flutter_test.dart';
import 'package:my_space/main.dart';

void main() {
  testWidgets('My Personal Space dashboard renders', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyPersonalSpace());

    expect(find.text('MY SPACE'), findsOneWidget);
    expect(find.text('YOUR OVERVIEW'), findsOneWidget);
    expect(find.text('Your life, your space.'), findsOneWidget);
  });
}
