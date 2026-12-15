import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ryukomik_app/main.dart';
import 'package:ryukomik_app/models/app_update_config_model.dart';

void main() {
  testWidgets('bootstrap failure stays on error page and can retry', (
    tester,
  ) async {
    final bootstrap = Completer<void>();
    final retry = Completer<void>();
    var retries = 0;
    var updateChecks = 0;
    await tester.pumpWidget(
      MyApp(
        bootstrap: bootstrap.future,
        retryBootstrap: () {
          retries++;
          return retry.future;
        },
        checkForUpdate: () async {
          updateChecks++;
          return const AppUpdateStatus(
            currentVersion: '1.0.0',
            config: null,
            forceUpdate: false,
          );
        },
      ),
    );
    bootstrap.completeError(StateError('Storage unavailable'));
    await tester.pump();
    expect(find.text('Aplikasi gagal disiapkan.'), findsOneWidget);
    expect(updateChecks, 0);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    await tester.pump();
    expect(retries, 1);
    expect(find.text('Menyiapkan aplikasi...'), findsOneWidget);
    expect(updateChecks, 0);
  });

  testWidgets('shows force update page when app is outdated', (tester) async {
    const status = AppUpdateStatus(
      currentVersion: '1.0.0',
      config: AppUpdateConfigModel(
        minimumVersion: '1.0.1',
        latestVersion: '1.0.1',
        updateUrl: 'https://sites.google.com/view/ryukomik/download',
        message: 'Update dibutuhkan.',
      ),
      forceUpdate: true,
    );

    await tester.pumpWidget(
      MyApp(bootstrap: Future.value(), initialUpdateStatus: status),
    );
    await tester.pump();

    expect(find.text('Update Dibutuhkan'), findsOneWidget);
    expect(find.text('Versi kamu'), findsOneWidget);
    expect(find.text('1.0.0'), findsOneWidget);
  });
}
