// Cross-platform build & run helper (Linux / Windows / macOS).
//
// Usage:  dart tool/dev.dart [command] [options] [-- extra flutter args]
//    or:  ./dev [command] ...        (Linux / macOS)
//         dev [command] ...          (Windows, cmd or PowerShell)
//
// Commands:
//   run       (default) ensure a device/emulator is up, then `flutter run`
//   build     `flutter build apk` (debug unless --release)
//   emulator  just make sure an emulator is running and booted
//   devices   list connected devices and available AVDs
//   setup     only run the preflight (install the SDK/NDK your Flutter needs)
//
// Options:
//   --avd <name>     AVD to launch (default: $RIDEMAXXING_AVD, else first AVD)
//   --release        release mode for run/build
//   --cold           cold-boot the emulator (ignore saved snapshot)
//   --no-gpu-hint    don't auto-pick the NVIDIA dGPU on Linux hybrid laptops
//   --timeout <sec>  boot timeout (default 240)
//   --skip-preflight don't check/install Android SDK components before build/run
//   -h, --help

import 'dart:async';
import 'dart:io';

const _usage = '''
Usage: dev [run|build|emulator|devices|setup] [options] [-- extra flutter args]

  run        (default) start emulator if needed, wait for boot, flutter run
  build      flutter build apk (debug, or --release)
  emulator   only ensure an emulator is running and booted
  devices    list adb devices and available AVDs
  setup      install the Android SDK platform / NDK your Flutter version needs

Options:
  --avd <name>     AVD to use (default: \$RIDEMAXXING_AVD or the first AVD)
  --release        release build / run
  --cold           cold boot (skip snapshot)
  --no-gpu-hint    don't force NVIDIA dGPU offload on Linux
  --timeout <sec>  boot timeout in seconds (default 240)
  --skip-preflight skip the SDK/NDK check before build/run
''';

late final String sdk;
late final String adb;
late final String emulatorBin;

Future<void> main(List<String> argv) async {
  final flutterArgs = <String>[];
  final dd = argv.indexOf('--');
  final args = dd == -1 ? [...argv] : argv.sublist(0, dd);
  if (dd != -1) flutterArgs.addAll(argv.sublist(dd + 1));

  var command = 'run';
  String? avd = Platform.environment['RIDEMAXXING_AVD'];
  var release = false, cold = false, gpuHint = true, preflight = true;
  var timeout = 240;

  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    switch (a) {
      case 'run' || 'build' || 'emulator' || 'devices' || 'setup':
        command = a;
      case '--avd':
        avd = _next(args, ++i, a);
      case '--release':
        release = true;
      case '--cold':
        cold = true;
      case '--no-gpu-hint':
        gpuHint = false;
      case '--skip-preflight':
        preflight = false;
      case '--timeout':
        timeout = int.tryParse(_next(args, ++i, a)) ?? _die('--timeout needs a number');
      case '-h' || '--help':
        stdout.write(_usage);
        return;
      default:
        _die('Unknown argument "$a"\n\n$_usage');
    }
  }

  _locateSdk();

  if (command == 'setup' || ((command == 'build' || command == 'run') && preflight)) {
    await _preflight();
    if (command == 'setup') return;
  }

  if (command == 'build') {
    exit(await _flutter(['build', 'apk', release ? '--release' : '--debug', ...flutterArgs]));
  }

  if (command == 'devices') {
    stdout.writeln((await _run(adb, ['devices', '-l'])).stdout);
    stdout.writeln('Available AVDs:\n  ${(await _listAvds()).join('\n  ')}');
    return;
  }

  final serial = await _ensureDevice(avd: avd, cold: cold, gpuHint: gpuHint, timeout: timeout);

  if (command == 'emulator') return;

  exit(await _flutter(['run', '-d', serial, if (release) '--release', ...flutterArgs]));
}

// ---------------------------------------------------------------- SDK lookup

void _locateSdk() {
  final env = Platform.environment;
  final home = env['HOME'] ?? env['USERPROFILE'] ?? '';
  final candidates = <String?>[
    env['ANDROID_HOME'],
    env['ANDROID_SDK_ROOT'],
    _sdkFromLocalProperties(),
    if (Platform.isWindows) '${env['LOCALAPPDATA']}\\Android\\Sdk',
    if (Platform.isMacOS) '$home/Library/Android/sdk',
    if (Platform.isLinux) '$home/Android/Sdk',
  ];
  final found = candidates.whereType<String>().where((p) => p.isNotEmpty && Directory(p).existsSync());
  if (found.isEmpty) {
    _die('Android SDK not found. Set ANDROID_HOME or install it via Android Studio.');
  }
  sdk = found.first;
  final exe = Platform.isWindows ? '.exe' : '';
  final sep = Platform.pathSeparator;
  adb = '$sdk${sep}platform-tools${sep}adb$exe';
  emulatorBin = '$sdk${sep}emulator${sep}emulator$exe';
  if (!File(adb).existsSync()) _die('adb not found at $adb (install "Android SDK Platform-Tools").');
}

String? _sdkFromLocalProperties() => _localProperty('sdk.dir');

String? _localProperty(String key) {
  final f = File('android${Platform.pathSeparator}local.properties');
  if (!f.existsSync()) return null;
  for (final line in f.readAsLinesSync()) {
    if (line.startsWith('$key=')) {
      // local.properties escapes ':' and '\' on Windows (C\:\\Users\\...)
      return line.substring(key.length + 1).replaceAll(r'\:', ':').replaceAll(r'\\', r'\');
    }
  }
  return null;
}

// ---------------------------------------------------------------- preflight
//
// Nothing here is hardcoded: the required versions are read from the Flutter
// SDK installed on *this* machine, so teammates on different Flutter versions
// each get what their Flutter expects.

String? _flutterRoot() {
  // `dart` normally lives at <flutter>/bin/cache/dart-sdk/bin/dart
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 4; i++) {
    dir = dir.parent;
  }
  final sep = Platform.pathSeparator;
  if (File('${dir.path}${sep}bin${sep}flutter').existsSync()) return dir.path;
  return _localProperty('flutter.sdk');
}

/// Reads `val <name>: Type = <value>` from a Flutter Gradle plugin source file.
String? _flutterGradleConst(String root, String file, String name) {
  final f = File([root, 'packages', 'flutter_tools', 'gradle', 'src', 'main', 'kotlin', file]
      .join(Platform.pathSeparator));
  if (!f.existsSync()) return null;
  final m = RegExp('val $name\\s*:\\s*\\w+\\s*=\\s*([^\\n]+)').firstMatch(f.readAsStringSync());
  if (m == null) return null;
  final v = m.group(1)!.trim();
  // `36`, `"28.2.13676358"`, or `Version(8, 14, 0)`
  final call = RegExp(r'\((\d+),\s*(\d+),\s*(\d+)\)').firstMatch(v);
  if (call != null) return '${call[1]}.${call[2]}.${call[3]}';
  return v.replaceAll('"', '');
}

int _cmpVersion(String a, String b) {
  final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  for (var i = 0; i < 3; i++) {
    final d = (i < pa.length ? pa[i] : 0) - (i < pb.length ? pb[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}

Future<void> _preflight() async {
  final root = _flutterRoot();
  if (root == null) {
    _info('Could not locate the Flutter SDK, skipping preflight.');
    return;
  }
  final sep = Platform.pathSeparator;
  final compileSdk = _flutterGradleConst(root, 'FlutterExtension.kt', 'compileSdkVersion');
  final ndk = _flutterGradleConst(root, 'FlutterExtension.kt', 'ndkVersion');
  final minGradle = _flutterGradleConst(root, 'DependencyVersionChecker.kt', 'errorGradleVersion');

  // Gradle wrapper: the one thing that must live in a committed file.
  final wrapper = File('android${sep}gradle${sep}wrapper${sep}gradle-wrapper.properties');
  if (minGradle != null && wrapper.existsSync()) {
    final m = RegExp(r'gradle-([\d.]+)-').firstMatch(wrapper.readAsStringSync());
    if (m != null && _cmpVersion(m[1]!, minGradle) < 0) {
      _die('Gradle wrapper is ${m[1]} but your Flutter needs >= $minGradle.\n'
          '      Bump distributionUrl in ${wrapper.path} (newer Gradle is fine for older Flutter).');
    }
  }

  final packages = <String>[
    if (compileSdk != null && !Directory('$sdk${sep}platforms${sep}android-$compileSdk').existsSync())
      'platforms;android-$compileSdk',
    if (ndk != null && !Directory('$sdk${sep}ndk$sep$ndk').existsSync()) 'ndk;$ndk',
  ];
  final licensesAccepted = File('$sdk${sep}licenses${sep}android-sdk-license').existsSync();

  if (packages.isEmpty && licensesAccepted) {
    _info('SDK ok (compileSdk $compileSdk, NDK $ndk)');
    return;
  }

  final sdkmanager = _findSdkManager();
  if (sdkmanager == null) {
    _die('Missing: ${[...packages, if (!licensesAccepted) 'SDK licenses'].join(', ')}\n'
        '      and "Android SDK Command-line Tools" are not installed, so I can\'t install them.\n'
        '      Android Studio → Settings → Languages & Frameworks → Android SDK → SDK Tools →\n'
        '      tick "Android SDK Command-line Tools (latest)", then rerun.');
  }

  if (!licensesAccepted) {
    _info('Accepting Android SDK licenses...');
    await _sdkManager(sdkmanager, ['--licenses']);
  }
  if (packages.isNotEmpty) {
    _info('Installing what your Flutter needs: ${packages.join(', ')}');
    final code = await _sdkManager(sdkmanager, ['--install', ...packages]);
    if (code != 0) _die('sdkmanager failed (exit $code).');
  }
}

String? _findSdkManager() {
  final sep = Platform.pathSeparator;
  final name = Platform.isWindows ? 'sdkmanager.bat' : 'sdkmanager';
  final latest = File('$sdk${sep}cmdline-tools${sep}latest${sep}bin$sep$name');
  if (latest.existsSync()) return latest.path;
  final dir = Directory('$sdk${sep}cmdline-tools');
  if (!dir.existsSync()) return null;
  for (final d in dir.listSync().whereType<Directory>()) {
    final f = File('${d.path}${sep}bin$sep$name');
    if (f.existsSync()) return f.path;
  }
  return null;
}

/// Runs sdkmanager, auto-answering "y" to license prompts.
Future<int> _sdkManager(String exe, List<String> args) async {
  final p = await Process.start(exe, ['--sdk_root=$sdk', ...args], runInShell: Platform.isWindows);
  p.stdout.listen((_) {}); // drain (progress bars are noisy)
  p.stderr.listen(stderr.add);
  final yes = Timer.periodic(const Duration(milliseconds: 300), (_) {
    try {
      p.stdin.writeln('y');
    } catch (_) {}
  });
  final code = await p.exitCode;
  yes.cancel();
  return code;
}

// ----------------------------------------------------------- device handling

/// Returns {serial: state} for everything adb sees.
Future<Map<String, String>> _adbDevices() async {
  final out = (await _run(adb, ['devices'])).stdout as String;
  final map = <String, String>{};
  for (final line in out.split('\n').skip(1)) {
    final parts = line.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) map[parts[0]] = parts[1];
  }
  return map;
}

Future<List<String>> _listAvds() async {
  if (!File(emulatorBin).existsSync()) return [];
  final out = (await _run(emulatorBin, ['-list-avds'])).stdout as String;
  return out
      .split('\n')
      .map((l) => l.trim())
      // newer emulators print INFO/WARNING lines on stdout too
      .where((l) => l.isNotEmpty && !l.contains('|') && !l.startsWith('INFO'))
      .toList();
}

Future<String> _ensureDevice({
  String? avd,
  required bool cold,
  required bool gpuHint,
  required int timeout,
}) async {
  await _run(adb, ['start-server']);
  final before = await _adbDevices();

  // 1. Something already connected and usable? Prefer emulators.
  final ready = before.entries.where((e) => e.value == 'device').map((e) => e.key).toList()
    ..sort((a, b) => (b.startsWith('emulator-') ? 1 : 0) - (a.startsWith('emulator-') ? 1 : 0));
  if (ready.isNotEmpty) {
    final s = ready.first;
    if (await _bootCompleted(s)) {
      _info('Using already-running device $s');
      return s;
    }
    _info('$s is connected but still booting...');
    await _waitForBoot(s, timeout);
    return s;
  }

  // An emulator that's mid-boot shows up as offline — wait for it instead of starting another.
  final booting = before.entries.where((e) => e.key.startsWith('emulator-')).map((e) => e.key);
  if (booting.isNotEmpty) {
    _info('Emulator ${booting.first} is ${before[booting.first]}, waiting for it...');
    await _waitForBoot(booting.first, timeout);
    return booting.first;
  }

  // 2. Launch one.
  if (!File(emulatorBin).existsSync()) {
    _die('No device connected and the Android Emulator is not installed '
        '(SDK Manager → SDK Tools → Android Emulator).');
  }
  final avds = await _listAvds();
  if (avds.isEmpty) _die('No AVDs found. Create one in Android Studio → Device Manager.');
  final chosen = avd ?? avds.first;
  if (!avds.contains(chosen)) _die('AVD "$chosen" not found. Available: ${avds.join(', ')}');

  final emuArgs = ['-avd', chosen, if (cold) '-no-snapshot-load'];
  final env = <String, String>{};
  if (gpuHint && Platform.isLinux && _hasNvidiaHybrid()) {
    // Same thing `prime-run` does, but works on any distro.
    env.addAll({
      '__NV_PRIME_RENDER_OFFLOAD': '1',
      '__GLX_VENDOR_LIBRARY_NAME': 'nvidia',
      '__VK_LAYER_NV_optimus': 'NVIDIA_only',
    });
    emuArgs.addAll(['-gpu', 'host']);
    _info('NVIDIA hybrid GPU detected → offloading emulator to dGPU (disable with --no-gpu-hint)');
  }

  _info('Starting emulator "$chosen"...');
  await Process.start(
    emulatorBin,
    emuArgs,
    environment: env,
    mode: ProcessStartMode.detached, // keeps running after this script exits
  );

  // 3. Wait for the new emulator serial to appear.
  final deadline = DateTime.now().add(Duration(seconds: timeout));
  String? serial;
  while (serial == null) {
    if (DateTime.now().isAfter(deadline)) _die('Emulator never showed up in `adb devices`.');
    await Future.delayed(const Duration(seconds: 2));
    final now = await _adbDevices();
    serial = now.keys.where((k) => k.startsWith('emulator-') && !before.containsKey(k)).firstOrNull;
  }
  await _waitForBoot(serial, timeout);
  return serial;
}

Future<bool> _bootCompleted(String serial) async {
  final r = await _run(adb, ['-s', serial, 'shell', 'getprop', 'sys.boot_completed']);
  return (r.stdout as String).trim() == '1';
}

Future<void> _waitForBoot(String serial, int timeout) async {
  final sw = Stopwatch()..start();
  var unauthorizedSince = -1;
  stdout.write('Waiting for $serial to boot');
  while (true) {
    if (await _bootCompleted(serial)) break;
    final state = (await _adbDevices())[serial];
    final t = sw.elapsed.inSeconds;
    if (state == 'unauthorized' && unauthorizedSince < 0) unauthorizedSince = t;
    if (state == 'unauthorized' && t - unauthorizedSince > 60) {
      stdout.writeln();
      _die('$serial stays "unauthorized". Usually the Android Emulator is older than the '
          'system image: update it (SDK Manager → SDK Tools → Android Emulator, or '
          '`sdkmanager emulator`), then cold boot with --cold.');
    }
    if (t > timeout) {
      stdout.writeln();
      _die('Timed out after ${timeout}s waiting for $serial (state: $state). '
          'Try --cold or a longer --timeout.');
    }
    stdout.write('.');
    await Future.delayed(const Duration(seconds: 3));
  }
  stdout.writeln(' ready (${sw.elapsed.inSeconds}s)');
}

bool _hasNvidiaHybrid() {
  // NVIDIA proprietary/open driver loaded AND there is more than one GPU.
  if (!File('/proc/driver/nvidia/version').existsSync()) return false;
  try {
    final cards = Directory('/sys/class/drm')
        .listSync()
        .where((e) => RegExp(r'card\d+$').hasMatch(e.path))
        .length;
    return cards > 1;
  } catch (_) {
    return false;
  }
}

// ------------------------------------------------------------------ helpers

Future<ProcessResult> _run(String exe, List<String> args) =>
    Process.run(exe, args, runInShell: false);

Future<int> _flutter(List<String> args) async {
  _info('flutter ${args.join(' ')}');
  // flutter is flutter.bat on Windows → needs a shell.
  final p = await Process.start('flutter', args,
      mode: ProcessStartMode.inheritStdio, runInShell: Platform.isWindows);
  return p.exitCode;
}

String _next(List<String> args, int i, String flag) =>
    i < args.length ? args[i] : _die('$flag needs a value');

void _info(String msg) => stdout.writeln('\x1B[36m[dev]\x1B[0m $msg');

Never _die(String msg) {
  stderr.writeln('\x1B[31m[dev] $msg\x1B[0m');
  exit(1);
}
