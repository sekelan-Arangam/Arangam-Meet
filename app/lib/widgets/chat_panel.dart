import 'package:flutter/material.dart';
import '../l10n/arangam_strings.dart';
import '../services/meeting_controller.dart';
import '../theme/arangam_theme.dart';
import 'frosted_glass_panel.dart';

/// Frosted-glass in-meeting chat panel powered by LiveKit data packets.
class ChatPanel extends StatefulWidget {
  final MeetingController controller;
  final VoidCallback onClose;

  const ChatPanel({
    super.key,
    required this.controller,
    required this.onClose,
  });

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    widget.controller.sendChatMessage(text);
    _input.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ArangamStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final messages = widget.controller.messages;

    return FrostedGlassPanel(
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(26),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 18,
                color: ArangamColors.templeGold,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.chat,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              IconButton(
                onPressed: widget.onClose,
                icon: const Icon(Icons.close_rounded, size: 20),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const Divider(height: 16),
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Text(
                      s.noMessagesYet,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                    ),
                  )
                : ListView.separated(
                    controller: _scroll,
                    itemCount: messages.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final m = messages[index];
                      final hh = m.timestamp.hour.toString().padLeft(2, '0');
                      final mm = m.timestamp.minute.toString().padLeft(2, '0');
                      return Align(
                        alignment: m.isLocal
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 250),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: m.isLocal
                                ? ArangamColors.templeGold
                                    .withValues(alpha: isDark ? 0.24 : 0.30)
                                : (isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : ArangamColors.deepMaroon
                                        .withValues(alpha: 0.08)),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: ArangamColors.templeGold
                                  .withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      m.isLocal ? s.youLabel : m.senderName,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: ArangamColors.templeGold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '$hh:$mm',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(m.text, style: const TextStyle(fontSize: 13.5)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: s.chatPlaceholder,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: ArangamColors.templeGold,
                  foregroundColor: ArangamColors.obsidianMaroon,
                ),
                onPressed: _send,
                icon: const Icon(Icons.send_rounded, size: 19),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
