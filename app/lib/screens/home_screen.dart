import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../l10n/arangam_strings.dart';
import '../models/room_type.dart';
import '../state/app_settings.dart';
import '../theme/arangam_theme.dart';
import '../utils/meeting_code.dart';
import '../widgets/frosted_glass_panel.dart';
import '../widgets/kolam_border.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _joinController = TextEditingController();
  RoomType _selectedRoomType = RoomType.casual;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AppSettings>();
    _nameController.text = settings.displayName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _joinController.dispose();
    super.dispose();
  }

  Future<void> _createStage() async {
    final s = ArangamStrings.of(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = s.enterNameError);
      return;
    }
    setState(() => _errorText = null);
    await context.read<AppSettings>().setDisplayName(name);
    final code = MeetingCode.generate();
    if (!mounted) return;
    context.go('/room/$code?host=1&type=${_selectedRoomType.id}');
  }

  Future<void> _joinStage() async {
    final s = ArangamStrings.of(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = s.enterNameError);
      return;
    }
    final code = MeetingCode.extract(_joinController.text);
    if (code == null) {
      setState(() => _errorText = s.invalidCodeError);
      return;
    }
    setState(() => _errorText = null);
    await context.read<AppSettings>().setDisplayName(name);
    if (!mounted) return;
    context.go('/room/$code');
  }

  void _openServerSettingsDialog() {
    final s = ArangamStrings.of(context);
    final settings = context.read<AppSettings>();
    final urlCtrl = TextEditingController(text: settings.tokenServerUrl);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.serverSettings),
        content: TextField(
          controller: urlCtrl,
          decoration: InputDecoration(
            labelText: s.tokenServerUrl,
            hintText: 'https://arangam-token-server.onrender.com',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              await settings.setTokenServerUrl(urlCtrl.text);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ArangamStrings.of(context);
    final settings = context.watch<AppSettings>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.65),
            radius: 1.35,
            colors: isDark
                ? const [
                    Color(0xFF4F1622),
                    ArangamColors.maroonSurface,
                    ArangamColors.obsidianMaroon,
                  ]
                : const [
                    Color(0xFFFDF8F0),
                    ArangamColors.cream,
                    Color(0xFFEEDDC2),
                  ],
          ),
        ),
        child: KolamBorderOverlay(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top bar: brand & language/theme/settings pills
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: ArangamColors.deepMaroon,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: ArangamColors.templeGold,
                                width: 1.4,
                              ),
                            ),
                            child: const Icon(
                              Icons.theater_comedy_rounded,
                              color: ArangamColors.templeGold,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.appTitle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        color: isDark
                                            ? ArangamColors.templeGold
                                            : ArangamColors.deepMaroon,
                                        letterSpacing: 0.8,
                                      ),
                                ),
                                Text(
                                  s.appSubtitle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.72),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          // Language toggle
                          OutlinedButton(
                            onPressed: settings.toggleLanguage,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                            child: Text(
                              settings.locale.languageCode == 'en'
                                  ? 'தமிழ்'
                                  : 'EN',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Theme toggle
                          IconButton.outlined(
                            tooltip: isDark ? s.lightTheme : s.darkTheme,
                            onPressed: settings.toggleTheme,
                            icon: Icon(
                              isDark
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                            ),
                          ),
                          const SizedBox(width: 4),
                          // Server settings
                          IconButton.outlined(
                            tooltip: s.serverSettings,
                            onPressed: _openServerSettingsDialog,
                            icon: const Icon(Icons.tune_rounded),
                          ),
                        ],
                      ),

                      const SizedBox(height: 28),

                      // Display Name input
                      FrostedGlassPanel(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _nameController,
                              decoration: InputDecoration(
                                labelText: s.displayName,
                                hintText: s.displayNameHint,
                                prefixIcon: const Icon(Icons.person_rounded),
                              ),
                            ),
                            if (_errorText != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                _errorText!,
                                style: const TextStyle(
                                  color: ArangamColors.danger,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Responsive two-column Create vs Join panels
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth > 720;
                          final createCard = _buildCreateCard(context, s);
                          final joinCard = _buildJoinCard(context, s);

                          if (wide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: createCard),
                                const SizedBox(width: 18),
                                Expanded(flex: 2, child: joinCard),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              createCard,
                              const SizedBox(height: 18),
                              joinCard,
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCreateCard(BuildContext context, ArangamStrings s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FrostedGlassPanel(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.chooseRoomType,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: MediaQuery.of(context).size.width > 520 ? 2 : 1,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: MediaQuery.of(context).size.width > 520 ? 2.25 : 3.2,
            children: RoomType.values.map((type) {
              final selected = _selectedRoomType == type;
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => setState(() => _selectedRoomType = type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: selected
                        ? ArangamColors.templeGold
                            .withValues(alpha: isDark ? 0.22 : 0.24)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.04)
                            : Colors.white.withValues(alpha: 0.5)),
                    border: Border.all(
                      color: selected
                          ? ArangamColors.templeGold
                          : ArangamColors.templeGold.withValues(alpha: 0.22),
                      width: selected ? 1.8 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        type.icon,
                        color: selected
                            ? ArangamColors.templeGold
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.72),
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              type.label(s),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              type.description(s),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.72),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _createStage,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: Text(s.createMeeting),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJoinCard(BuildContext context, ArangamStrings s) {
    return FrostedGlassPanel(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.joinMeeting,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _joinController,
            textInputAction: TextInputAction.go,
            onSubmitted: (_) => _joinStage(),
            decoration: InputDecoration(
              labelText: s.meetingCodeOrLink,
              hintText: s.meetingCodeHint,
              prefixIcon: const Icon(Icons.link_rounded),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _joinStage,
              icon: const Icon(Icons.login_rounded),
              label: Text(s.joinMeeting),
            ),
          ),
        ],
      ),
    );
  }
}
