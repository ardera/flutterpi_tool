// ignore_for_file: implementation_imports

import 'dart:io' as io;

import 'package:flutterpi_tool/src/fltool/common.dart';
import 'package:flutterpi_tool/src/fltool/globals.dart' as globals;
import 'package:process/process.dart' show ProcessManager;

/// A [ToolContext] that only builds the real context on first access.
///
/// [TestCommand] requires a [ToolContext] at construction time, but command
/// construction can happen where the flutterpi_tool globals are not yet
/// initialized (test contexts, help generation). Deferring construction keeps
/// those paths working while still providing the real context at runtime.
class LazyFlutterpiToolContext implements ToolContext {
  ToolContext? _real;

  ToolContext get _delegate => _real ??= createFlutterpiToolContext();

  @override
  Artifacts get artifacts => _delegate.artifacts;
  @override
  BotDetector get botDetector => _delegate.botDetector;
  @override
  Cache get cache => _delegate.cache;
  @override
  Config get config => _delegate.config;
  @override
  CustomDevicesConfig get customDevicesConfig => _delegate.customDevicesConfig;
  @override
  FlutterVersion get flutterVersion => _delegate.flutterVersion;
  @override
  FileSystem get fs => _delegate.fs;
  @override
  Git get git => _delegate.git;
  @override
  LocalEngineLocator get localEngineLocator => _delegate.localEngineLocator;
  @override
  Logger get logger => _delegate.logger;
  @override
  TestCompilerNativeAssetsBuilder? get nativeAssetsBuilder =>
      _delegate.nativeAssetsBuilder;
  @override
  OperatingSystemUtils get os => _delegate.os;
  // FlutterCommand's constructor reads outputPreferences when building its
  // argParser (for usage line wrapping), before any globals may exist. A
  // standalone default keeps construction safe; it only affects help text
  // wrapping.
  @override
  OutputPreferences get outputPreferences => OutputPreferences(
        wrapText: false,
        wrapColumn: 80,
      );
  @override
  PersistentToolState get persistentToolState => _delegate.persistentToolState;
  @override
  Platform get platform => _delegate.platform;
  @override
  PreRunValidator get preRunValidator => _delegate.preRunValidator;
  @override
  ProcessInfo get processInfo => _delegate.processInfo;
  @override
  ProcessManager get processManager => _delegate.processManager;
  @override
  ProcessUtils get processUtils => _delegate.processUtils;
  @override
  FlutterProjectFactory get projectFactory => _delegate.projectFactory;
  @override
  ShutdownHooks get shutdownHooks => _delegate.shutdownHooks;
  @override
  Signals get signals => _delegate.signals;
  @override
  Stdio get stdio => _delegate.stdio;
  @override
  SystemClock get systemClock => _delegate.systemClock;
  @override
  AnsiTerminal get terminal => _delegate.terminal;
  @override
  UserMessages get userMessages => _delegate.userMessages;
  @override
  FileSystemUtils get fileSystemUtils => _delegate.fileSystemUtils;
}

/// Builds a [ToolContext] from the flutterpi_tool context.
///
/// Flutter 3.50 made [ToolContext] a required dependency for
/// `FlutterCommand` subclasses and `FlutterCommandRunner`. The flutter tool
/// builds it in its own `runInContext`, but only exposes it through
/// `globals`-style accessors here, so we assemble it from those.
///
/// Must only be called inside the flutterpi_tool context zone.
ToolContext createFlutterpiToolContext() {
  final fs = globals.fs;
  final platform = globals.platform;
  final logger = globals.logger;
  final userMessages = globals.userMessages;
  final processUtils = globals.processUtils;
  // flutterpi_tool does not register PersistentToolState in its DI context,
  // so construct one directly instead of consulting the (null) instance.
  final persistentToolState = PersistentToolState(
    fileSystem: fs,
    logger: logger,
    platform: platform,
  );

  return ToolContext(
    artifacts: globals.artifacts!,
    botDetector: BotDetector(
      httpClientFactory: io.HttpClient.new,
      platform: platform,
      persistentToolState: persistentToolState,
    ),
    cache: globals.cache,
    config: globals.config,
    customDevicesConfig: CustomDevicesConfig(
      platform: platform,
      fileSystem: fs,
      logger: logger,
    ),
    flutterVersion: globals.flutterVersion,
    fs: fs,
    git: Git(currentPlatform: platform, runProcessWith: processUtils),
    localEngineLocator: LocalEngineLocator(
      platform: platform,
      logger: logger,
      fileSystem: fs,
      flutterRoot: Cache.flutterRoot!,
      userMessages: userMessages,
    ),
    logger: logger,
    os: globals.os,
    // Mirrors the flutter tool's default (flutterpi_tool registers no
    // OutputPreferences in its DI context).
    outputPreferences: OutputPreferences(
      wrapText: globals.stdio.hasTerminal,
      showColor: platform.stdoutSupportsAnsi,
      stdio: globals.stdio,
    ),
    persistentToolState: persistentToolState,
    platform: platform,
    preRunValidator:
        context.get<PreRunValidator>() ?? PreRunValidator(fileSystem: fs),
    processInfo: ProcessInfo(fs),
    processManager: globals.processManager,
    processUtils: processUtils,
    projectFactory: globals.projectFactory,
    shutdownHooks: globals.shutdownHooks,
    // Signals / systemClock / terminal / stdio fall back to the same defaults
    // the flutter tool uses when they are not registered in the context.
    signals: LocalSignals.instance,
    stdio: globals.stdio,
    systemClock: const SystemClock(),
    terminal: AnsiTerminal(
      stdio: globals.stdio,
      platform: platform,
      now: DateTime.now(),
      shutdownHooks: globals.shutdownHooks,
    ),
    userMessages: userMessages,
  );
}
