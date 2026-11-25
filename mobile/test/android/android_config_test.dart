import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/theme/student_tokens.dart';

import '../../tool/check_release.dart' show flavorMetaData;

/// The Android settings this issue relies on, read from the project files
/// (`flutter test` runs in the package folder).
void main() {
  String read(String path) => File(path).readAsStringSync();

  const mainManifest = 'android/app/src/main/AndroidManifest.xml';
  const debugManifest = 'android/app/src/debug/AndroidManifest.xml';
  const buildFile = 'android/app/build.gradle.kts';
  const backupRules = 'android/app/src/main/res/xml/backup_rules.xml';
  const extractionRules =
      'android/app/src/main/res/xml/data_extraction_rules.xml';

  /// The `<exclude …/>` entries of one rules block, as `domain:path`.
  Set<String> excludes(String xml) => {
    for (final m in RegExp(
      r'<exclude\s+domain="([^"]+)"\s+path="([^"]+)"\s*/>',
    ).allMatches(xml))
      '${m[1]}:${m[2]}',
  };

  const mustStayOnPhone = {
    // flutter_secure_storage: tokens, install id, language choice.
    'sharedpref:FlutterSecureStorage.xml',
    'sharedpref:FlutterSecureKeyStorage.xml',
    // The on-device crash log (lib/core/crash/crash_log.dart).
    'file:rvm_crash_log/',
  };

  group('backup exclusions (item 5)', () {
    test('the manifest points at both rule files', () {
      final manifest = read(mainManifest);

      expect(
        manifest,
        contains('android:fullBackupContent="@xml/backup_rules"'),
      );
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );
    });

    test('Android 11 and older: secure storage and crash log stay out', () {
      expect(excludes(read(backupRules)), containsAll(mustStayOnPhone));
    });

    test('Android 12+: out of cloud backup and device transfer alike', () {
      final xml = read(extractionRules);
      String block(String tag) =>
          RegExp('<$tag>(.*?)</$tag>', dotAll: true).firstMatch(xml)![1]!;

      expect(excludes(block('cloud-backup')), containsAll(mustStayOnPhone));
      expect(excludes(block('device-transfer')), containsAll(mustStayOnPhone));
    });
  });

  group('the Android project (item 1)', () {
    test('application id and name are the development defaults', () {
      expect(read(buildFile), contains('applicationId = "com.rvm.rvmstudent"'));
      expect(read(mainManifest), contains('android:label="@string/app_name"'));
    });

    test('the launcher label is in English and in Hindi, the same words as '
        'the app title', () {
      String label(String values) => RegExp(
        r'<string name="app_name">([^<]+)</string>',
      ).firstMatch(read('android/app/src/main/res/$values/strings.xml'))![1]!;
      String title(String arb) =>
          (jsonDecode(read('lib/l10n/$arb')) as Map)['appTitle'] as String;

      expect(label('values'), 'RVM Student');
      expect(label('values'), title('app_en.arb'));
      expect(label('values-hi'), 'RVM स्टूडेंट');
      expect(label('values-hi'), title('app_hi.arb'));
    });

    test('release signing reads the CI secrets or a git-ignored local key', () {
      final gradle = read(buildFile);

      expect(gradle, contains('ANDROID_UPLOAD_KEYSTORE_B64'));
      expect(gradle, contains('ANDROID_UPLOAD_KEYSTORE_PASSWORD'));
      expect(gradle, contains('ANDROID_UPLOAD_KEY_ALIAS'));
      expect(gradle, contains('ANDROID_UPLOAD_KEY_PASSWORD'));
      // A cable test may sign from android/key.properties instead; that file
      // carries no real value in git and is ignored.
      expect(gradle, contains('key.properties'));
      expect(gradle, contains('hasLocalKey'));
      expect(read('android/.gitignore'), contains('key.properties'));
      // One line for the CI size report's throwaway debug key, one for the
      // real release key (CI or the local file).
      expect(RegExp('signingConfig\\s*=').allMatches(gradle), hasLength(2));
      expect(gradle, contains('System.getenv("RVM_CI_SIZE_REPORT") == "true"'));
    });

    test('no release keystore is committed; the local folder is ignored', () {
      final keystores = Directory('android')
          .listSync(recursive: true)
          .whereType<File>()
          .where(
            (f) =>
                (f.path.endsWith('.jks') || f.path.endsWith('.keystore')) &&
                !f.path.contains('jks_file'),
          );

      expect(keystores, isEmpty);
      expect(read('android/.gitignore'), contains('app/jks_file/'));
    });

    test('Android only: no iOS, web or desktop target', () {
      for (final platform in ['ios', 'web', 'macos', 'linux', 'windows']) {
        expect(Directory(platform).existsSync(), isFalse, reason: platform);
      }
    });

    // This file covers Android's own network stack (Java and Kotlin code)
    // only. The app's API traffic goes through dart:io, which the Flutter
    // embedder does not hold to it: that rule is HostGuard's, tested with
    // real sockets in test/core/network/host_guard_test.dart.
    test('Android\'s own network stack (not Dart): plain HTTP only to this '
        'computer, only in debug builds', () {
      // Off everywhere (student_app #8, item 5); the debug build's network
      // security config takes precedence over the attribute.
      expect(
        read(mainManifest),
        contains('android:usesCleartextTraffic="false"'),
      );
      expect(read(mainManifest), isNot(contains('networkSecurityConfig')));
      expect(read(debugManifest), contains('@xml/network_security_config'));

      final config = read(
        'android/app/src/debug/res/xml/network_security_config.xml',
      );
      final domains = {
        for (final m in RegExp(
          r'<domain[^>]*>([^<]+)</domain>',
        ).allMatches(config))
          m[1]!.trim(),
      };
      expect(domains, {'127.0.0.1', 'localhost', '10.0.2.2'});
      expect(config, isNot(contains('<base-config')));
    });
  });

  group('release hardening (student_app #8, item 5)', () {
    /// The `release { ... }` block of the build file.
    String releaseBlock() {
      final gradle = read(buildFile);
      final start = gradle.indexOf('release {');
      expect(start, isNot(-1));
      var depth = 0;
      for (var i = start; i < gradle.length; i++) {
        if (gradle[i] == '{') depth++;
        if (gradle[i] == '}' && --depth == 0) {
          return gradle.substring(start, i + 1);
        }
      }
      fail('the release block does not close');
    }

    test('R8 code and resource shrinking are pinned on for release', () {
      final release = releaseBlock();

      expect(release, contains('isMinifyEnabled = true'));
      expect(release, contains('isShrinkResources = true'));
      expect(read(buildFile), isNot(contains('isMinifyEnabled = false')));
    });

    test('the target API level is Flutter\'s default, not a pinned number', () {
      expect(read(buildFile), contains('targetSdk = flutter.targetSdkVersion'));
      expect(read(buildFile), isNot(contains(RegExp(r'targetSdk\s*=\s*\d'))));
    });

    test('every component in the manifest says whether it is exported', () {
      final manifest = read(mainManifest);
      final components = RegExp(
        r'<(activity|activity-alias|service|receiver|provider)\b[^>]*>',
      ).allMatches(manifest).toList();

      expect(components, isNotEmpty);
      for (final c in components) {
        expect(c[0], contains('android:exported='), reason: c[0]);
      }
      // The launcher activity is the only one exported on purpose.
      expect(
        RegExp('android:exported="true"').allMatches(manifest),
        hasLength(1),
      );
    });

    test('release builds are prod, obfuscated, and keep their symbol files '
        'and obfuscation maps', () {
      final script = read('tool/build_release.sh');

      for (final build in [
        'build appbundle mapping.txt appbundle',
        // The universal APK: the pilot build (README, "Version codes").
        'build apk mapping.txt apk\n',
        // Each per-ABI APK is its own Gradle build and R8 run, so it keeps
        // its own R8 mapping: one per ABI, none overwritten.
        'build apk-per-abi "mapping.\$dart_abi.txt" \\\n'
            '    apk --split-per-abi --target-platform "\$dart_abi"',
      ]) {
        expect(script, contains(build), reason: build);
      }
      expect(script, contains('--obfuscate'));
      expect(script, contains(r'--split-debug-info="$out"'));
      expect(script, contains('--dart-define=FLAVOR=prod'));
      expect(script, contains(r'cp "$mapping" "$out/$kept"'));
      // One Dart obfuscation map per ABI, kept for every build once its
      // libapp.so is shown to be the same.
      expect(
        script,
        contains(
          '--extra-gen-snapshot-options=--save-obfuscation-map='
          r'"$PWD/$symbols/apk-per-abi/app.$dart_abi.obfuscation.map.json"',
        ),
      );
      expect(script, contains(r'cp "$map" "$symbols/$name/"'));
      // Symbol files and maps never enter git (mobile/.gitignore).
      expect(read('.gitignore'), contains('app.*.symbols'));
      expect(read('.gitignore'), contains('app.*.map.json'));
      expect(read('.gitignore'), contains('/build/'));
    });

    test('a release build refuses any FLAVOR but prod, before building', () {
      // A stand-in for flutter on PATH: if the script ever got as far as
      // `flutter clean`, the stand-in fails and nothing is cleaned or built.
      final bin = Directory.systemTemp.createTempSync('rvm_no_flutter_');
      addTearDown(() => bin.deleteSync(recursive: true));
      File(
        '${bin.path}/flutter',
      ).writeAsStringSync('#!/bin/sh\necho reached flutter >&2\nexit 99\n');
      Process.runSync('chmod', ['+x', '${bin.path}/flutter']);

      for (final args in [
        ['--dart-define=FLAVOR=dev'],
        ['--dart-define', 'FLAVOR=Dev'],
        ['--dart-define=FLAVOR=DEV'],
        ['--dart-define=FLAVOR='],
        ['--dart-define=FLAVOR=prod', '--dart-define=FLAVOR=dev'],
      ]) {
        final result = Process.runSync(
          'bash',
          ['tool/build_release.sh', ...args],
          environment: {'PATH': '${bin.path}:/usr/bin:/bin'},
          includeParentEnvironment: false,
        );

        expect(result.exitCode, 64, reason: '$args');
        expect(
          result.stderr,
          contains('release builds are prod builds'),
          reason: '$args',
        );
        expect(result.stderr, isNot(contains('reached flutter')));
      }
    });

    test('the FLAVOR guard reads prod in any case, as Dart and Gradle do', () {
      // The same stand-in: an accepted FLAVOR gets as far as `flutter clean`.
      final bin = Directory.systemTemp.createTempSync('rvm_no_flutter_');
      addTearDown(() => bin.deleteSync(recursive: true));
      File(
        '${bin.path}/flutter',
      ).writeAsStringSync('#!/bin/sh\necho reached flutter >&2\nexit 99\n');
      Process.runSync('chmod', ['+x', '${bin.path}/flutter']);

      for (final args in [
        ['--dart-define=FLAVOR=prod'],
        ['--dart-define=FLAVOR=Prod'],
        ['--dart-define', 'FLAVOR=PROD'],
        ['--dart-define=FLAVOR= prod '],
      ]) {
        final result = Process.runSync(
          'bash',
          ['tool/build_release.sh', ...args],
          environment: {'PATH': '${bin.path}:/usr/bin:/bin'},
          includeParentEnvironment: false,
        );

        expect(result.exitCode, 99, reason: '$args');
        expect(result.stderr, contains('reached flutter'), reason: '$args');
        expect(
          result.stderr,
          isNot(contains('release builds are prod builds')),
          reason: '$args',
        );
      }
    });

    test('the build records its flavor in the manifest for the release '
        'check (check 7)', () {
      final gradle = read(buildFile);

      // The FLAVOR dart-define as Dart reads it: the last one, trimmed and
      // lower-cased.
      expect(gradle, contains('project.findProperty("dart-defines")'));
      expect(gradle, contains('.lastOrNull { it.startsWith("FLAVOR=") }'));
      expect(gradle, contains('?.lowercase()'));
      // With no FLAVOR, a release build is prod and any other build dev, as
      // StudentEnv.resolve decides.
      expect(
        gradle,
        contains(
          'manifestPlaceholders["studentFlavor"] = '
          'dartFlavor.ifEmpty { "dev" }',
        ),
      );
      expect(
        releaseBlock(),
        contains(
          'manifestPlaceholders["studentFlavor"] = '
          'dartFlavor.ifEmpty { "prod" }',
        ),
      );
      final manifest = read(mainManifest);
      expect(manifest, contains('android:name="$flavorMetaData"'));
      expect(manifest, contains(r'android:value="${studentFlavor}"'));
    });
  });

  // student_app #102: the logo takes the rvm-ds@1 orange everywhere it is
  // baked into a file, as the app's own logo (RvmMark, the palette's
  // accent) already does. The grounds stay Ironwood until the design owner
  // decides them (plan question Q-S1).
  group('the logo colour (#102)', () {
    const logo = '#FE7300';
    const oldLogo = '#F84E28';
    const ironwood = '#331714';
    const foreground =
        'android/app/src/main/res/drawable/ic_launcher_foreground.xml';
    const legacyIcon = 'android/app/src/main/res/mipmap-anydpi/ic_launcher.xml';
    const colours = 'android/app/src/main/res/values/colors.xml';
    const web = '../apps/web/index.html';

    List<String> fills(String xml) => [
      for (final m in RegExp(r'android:fillColor="([^"]+)"').allMatches(xml))
        m[1]!.toUpperCase(),
    ];

    test('the palette\'s accent is the logo orange', () {
      expect(
        StudentPalette.light.accent,
        Color(int.parse('FF${logo.substring(1)}', radix: 16)),
      );
    });

    test('the adaptive icon draws the wordmark in the logo orange', () {
      expect(fills(read(foreground)), [logo]);
    });

    test('Android 7\'s icon: the wordmark in the logo orange on the '
        'Ironwood square', () {
      expect(fills(read(legacyIcon)), [ironwood, logo]);
    });

    test('the launcher ground and the splash stay Ironwood', () {
      final xml = read(colours);
      expect(
        xml,
        contains('<color name="ic_launcher_background">$ironwood</color>'),
      );
      expect(xml, contains('<color name="launch_navy">$ironwood</color>'));
    });

    test('the web favicon draws the logo orange on Ironwood; the browser '
        'bar stays Ironwood', () {
      final html = read(web);
      final icon = RegExp(r'<link rel="icon"[^>]*>').firstMatch(html)![0]!;
      expect(icon, contains('fill=%22%23${logo.substring(1)}%22'));
      expect(icon, contains('fill=%22%23${ironwood.substring(1)}%22'));
      expect(html, contains('<meta name="theme-color" content="$ironwood" />'));
    });

    test('the old logo orange is left nowhere', () {
      final files = [
        ...Directory('android/app/src/main/res')
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.xml')),
        File(web),
      ];
      for (final file in files) {
        expect(
          file.readAsStringSync().toUpperCase(),
          isNot(contains(oldLogo.substring(1))),
          reason: file.path,
        );
      }
    });
  });
}
