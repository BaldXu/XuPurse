import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/domain/services/update_service.dart';

void main() {
  group('版本号比较', () {
    test('normalizeVersion 去掉 v 前缀与空白', () {
      expect(normalizeVersion('v0.5.0'), '0.5.0');
      expect(normalizeVersion(' V1.2.3 '), '1.2.3');
      expect(normalizeVersion('0.4.0'), '0.4.0');
    });

    test('主次修订段按数字比较', () {
      expect(compareVersions('0.5.0', '0.4.0'), greaterThan(0));
      expect(compareVersions('0.4.0', '0.4.0'), 0);
      expect(compareVersions('0.4.1', '0.4.0'), greaterThan(0));
      expect(compareVersions('1.0.0', '0.9.9'), greaterThan(0));
      // 段数不足补 0
      expect(compareVersions('0.4', '0.4.0'), 0);
    });

    test('构建号参与比较', () {
      expect(compareVersions('0.4.0+12', '0.4.0+11'), greaterThan(0));
      expect(compareVersions('0.4.0', '0.4.0+11'), lessThan(0));
    });

    test('只有远端更大才算有更新', () {
      final newer = AppRelease(
        tag: 'v0.5.0',
        version: '0.5.0',
        pageUrl: 'https://example.com',
      );
      final same = AppRelease(
        tag: 'v0.4.0',
        version: '0.4.0',
        pageUrl: 'https://example.com',
      );
      expect(isReleaseNewer(newer, '0.4.0+11'), isTrue);
      expect(isReleaseNewer(same, '0.4.0+11'), isFalse);
    });
  });

  group('Release JSON 解析', () {
    test('取 apk asset 的下载地址与大小', () {
      final release = AppRelease.fromJson({
        'tag_name': 'v0.5.0',
        'name': 'v0.5.0 — 检查更新',
        'html_url': 'https://github.com/BaldXu/XuPurse/releases/tag/v0.5.0',
        'draft': false,
        'prerelease': true,
        'published_at': '2026-12-01T00:00:00Z',
        'assets': [
          {
            'name': 'notes.txt',
            'size': 10,
            'browser_download_url': 'https://example.com/notes.txt',
          },
          {
            'name': 'app-release.apk',
            'size': 70954088,
            'browser_download_url': 'https://example.com/app.apk',
          },
        ],
      });
      expect(release, isNotNull);
      expect(release!.version, '0.5.0');
      expect(release.displayVersion, 'v0.5.0');
      expect(release.apkUrl, 'https://example.com/app.apk');
      expect(release.apkSize, 70954088);
      expect(release.publishedAt, isNotNull);
    });

    test('draft 忽略；缺 html_url 回退 releases 页', () {
      expect(
        AppRelease.fromJson({'tag_name': 'v9.9.9', 'draft': true}),
        isNull,
      );
      final release = AppRelease.fromJson({
        'tag_name': '0.4.1',
        'draft': false,
      });
      expect(release!.pageUrl, kUpdateReleasesPage);
      expect(release.apkUrl, isNull);
      expect(release.apkSize, 0);
    });

    test('tag 带构建号时保留', () {
      final release = AppRelease.fromJson({'tag_name': 'v0.4.0+11'});
      expect(release!.version, '0.4.0+11');
      expect(compareVersions(release.version, '0.4.0+10'), greaterThan(0));
    });
  });
}
