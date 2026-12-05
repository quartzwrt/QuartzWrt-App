// WP-19 更新页组件测试：有更新时展示版本/说明/下载入口。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/github.dart';
import 'package:quartzwrt_app/features/update/update_page.dart';
import 'package:quartzwrt_app/features/update/update_service.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';
import 'package:quartzwrt_app/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUpdateController extends AppUpdateController {
  @override
  Future<AppUpdateCheck> build() async {
    return AppUpdateCheck(
      currentVersion: '0.10.0',
      currentBuild: '25',
      fetch: ReleaseFetch(
        release: GithubRelease.fromJson({
          'tag_name': 'v0.11.0',
          'name': 'QuartzWrt App v0.11.0',
          'body': '新增功能\n修复问题',
          'published_at': '2026-12-05T00:00:00Z',
          'html_url': 'https://github.com/quartzwrt/QuartzWrt-App/releases',
          'assets': [
            {
              'name': 'app-arm64-v8a-release.apk',
              'browser_download_url': 'https://example/app.apk',
              'size': 1024,
            },
          ],
        }),
        stale: false,
      ),
      asset: const GithubAsset(
        name: 'app-arm64-v8a-release.apk',
        url: 'https://example/app.apk',
        size: 1024,
      ),
      comparison: -1,
    );
  }
}

void main() {
  testWidgets('update page shows new version and download action', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          appUpdateControllerProvider.overrideWith(_FakeUpdateController.new),
        ],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const UpdatePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('应用更新'), findsWidgets);
    expect(find.text('v0.11.0'), findsOneWidget);
    expect(find.text('新增功能\n修复问题'), findsOneWidget);
    expect(find.text('下载并安装'), findsOneWidget);
    expect(find.text('检查更新'), findsOneWidget);
  });
}
