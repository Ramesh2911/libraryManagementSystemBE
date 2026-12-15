import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_library_super_admin/app/app.dart';
import 'package:smart_library_super_admin/core/widgets/libwork_logo.dart';

void main() {
  testWidgets('LIBWORK Super Admin App initializes properly in Desktop Web resolution', (WidgetTester tester) async {
    // Set standard web desktop viewport (1440 x 900)
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const LibworkAdminApp());
    await tester.pumpAndSettle();

    // Verify Platform Executive Dashboard renders
    expect(find.text('Platform Executive Dashboard'), findsOneWidget);

    // Verify Super Admin sidebar and brand logo/title
    expect(find.byType(LibworkLogoBadge), findsWidgets);
    expect(find.text('SUPER ADMIN'), findsWidgets);

    // Verify Dashboard metrics cards render
    expect(find.text('TOTAL OWNERS'), findsOneWidget);
    expect(find.text('READING ROOMS'), findsOneWidget);
    expect(find.text('SEATS OCCUPIED'), findsOneWidget);

    // Verify system quick action buttons
    expect(find.text('Refresh'), findsOneWidget);
  });
}
