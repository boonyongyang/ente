import "package:ente_strings/ente_strings.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:photos/models/file/file.dart";
import "package:photos/ui/viewer/gallery/component/group/type.dart";

void main() {
  group("week group range", () {
    test("includes Monday through the final microsecond of Sunday", () {
      final nextMonday = DateTime(2026, 8, 24);
      final sundayFinalMicrosecond = nextMonday.subtract(
        const Duration(microseconds: 1),
      );

      final range = GroupType.week.getGroupRange(
        _fileAt(sundayFinalMicrosecond),
      );

      expect(range, (
        DateTime.utc(2026, 8, 17).microsecondsSinceEpoch,
        DateTime.utc(2026, 8, 24).microsecondsSinceEpoch - 1,
      ));
    });
  });

  testWidgets("day titles name yesterday across month boundaries", (
    tester,
  ) async {
    await tester.pumpWidget(
      Localizations(
        locale: const Locale("en"),
        delegates: StringsLocalizations.localizationsDelegates,
        child: const SizedBox.shrink(),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(SizedBox));

    String title(DateTime date, DateTime now) =>
        GroupType.day.dayTitleAt(context, date, now);

    final newYear = DateTime.utc(2027, 1, 1, 10);
    expect(title(DateTime.utc(2027, 1, 1, 9), newYear), "Today");
    expect(title(DateTime.utc(2026, 12, 31, 23), newYear), "Yesterday");
    expect(title(DateTime.utc(2026, 12, 30), newYear), "Wed, Dec 30, 2026");
    expect(
      title(DateTime.utc(2028, 2, 29), DateTime.utc(2028, 3)),
      "Yesterday",
    );
    expect(
      title(DateTime.utc(2026, 12, 23), DateTime.utc(2026, 12, 24)),
      "Yesterday",
    );
    expect(
      title(DateTime.utc(2026, 11, 23), DateTime.utc(2026, 12, 24)),
      "Mon, Nov 23",
    );
  });
}

EnteFile _fileAt(DateTime date) {
  return EnteFile()..creationTime = date.microsecondsSinceEpoch;
}
