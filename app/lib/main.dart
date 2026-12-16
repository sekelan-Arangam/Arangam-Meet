import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:provider/provider.dart';

import 'models/room_type.dart';
import 'screens/home_screen.dart';
import 'screens/lobby_screen.dart';
import 'screens/meeting_screen.dart';
import 'state/app_settings.dart';
import 'theme/arangam_theme.dart';
import 'utils/meeting_code.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  await LiveKitClient.initialize();

  final settings = AppSettings();
  await settings.load();

  runApp(
    ChangeNotifierProvider<AppSettings>.value(
      value: settings,
      child: const ArangamApp(),
    ),
  );
}

class ArangamApp extends StatefulWidget {
  const ArangamApp({super.key});

  @override
  State<ArangamApp> createState() => _ArangamAppState();
}

class _ArangamAppState extends State<ArangamApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/room/:code',
        builder: (context, state) {
          final rawCode = state.pathParameters['code'] ?? '';
          final code = MeetingCode.extract(rawCode) ?? MeetingCode.generate();
          final isHost = state.uri.queryParameters['host'] == '1';
          final roomType = RoomType.fromId(state.uri.queryParameters['type']);
          return LobbyScreen(
            roomCode: code,
            isHost: isHost,
            roomType: roomType,
          );
        },
      ),
      GoRoute(
        path: '/room/:code/live',
        builder: (context, state) {
          final rawCode = state.pathParameters['code'] ?? '';
          final code = MeetingCode.extract(rawCode) ?? MeetingCode.generate();
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};

          final settings = context.read<AppSettings>();
          final displayName = (extra['displayName'] as String?) ??
              (settings.displayName.isNotEmpty ? settings.displayName : 'Guest');

          return MeetingScreen(
            roomCode: code,
            displayName: displayName,
            isHost: extra['isHost'] == true,
            roomType: extra['roomType'] is RoomType
                ? extra['roomType'] as RoomType
                : RoomType.casual,
            enableCamera: extra['enableCamera'] is bool
                ? extra['enableCamera'] as bool
                : true,
            enableMic:
                extra['enableMic'] is bool ? extra['enableMic'] as bool : true,
            lowBandwidth: extra['lowBandwidth'] == true,
            videoDevice: extra['videoDevice'] as MediaDevice?,
            audioInputDevice: extra['audioInputDevice'] as MediaDevice?,
            audioOutputDevice: extra['audioOutputDevice'] as MediaDevice?,
          );
        },
      ),
    ],
    errorBuilder: (context, state) => const HomeScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();

    return MaterialApp.router(
      title: 'Arangam — அரங்கம்',
      debugShowCheckedModeBanner: false,
      theme: ArangamTheme.light(),
      darkTheme: ArangamTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: const [
        Locale('en'),
        Locale('ta'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
    );
  }
}
