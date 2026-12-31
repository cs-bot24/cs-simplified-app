import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart'
    show LogicalKeyboardKey, KeyDownEvent, HardwareKeyboard;
import 'package:provider/provider.dart';

import '../../providers/ai_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/ai_model.dart';
import '../../widgets/ai_content_renderer.dart';
import '../../widgets/ai_streaming_renderer.dart';
import '../../theme/app_tokens.dart';

class AiTutorScreen extends StatefulWidget {
  const AiTutorScreen({super.key});
  @override
  State<AiTutorScreen> createState() => _AiTutorScreenState();
}

class _AiTutorScreenState extends State<AiTutorScreen>
    with SingleTickerProviderStateMixin {
  final _controller  = TextEditingController();
  final _scrollCtrl  = ScrollController();
  final _inputFocus  = FocusNode();
  bool  _showSettings = false;

  // ── Scroll architecture ───────────────────────────────────────────────────
  // One ListView.builder is the only scrollable in this screen (see
  // _MessageList below). Auto-scroll only ever runs in two situations:
  //   1. A new message is appended AND the user is already near the
  //      bottom (or it's their own outgoing message — see _send()).
  //   2. The user explicitly taps the "↓ New Message" affordance.
  // Anything else (the AI response rendering, the typing indicator
  // ticking, theme rebuilds, etc.) must NEVER move the scroll position.
  bool _userScrolledUp = false;

  static const _kScrollThreshold = 80.0; // px from bottom = "near bottom"

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ai = context.read<AiProvider>();
      // Tie the on-screen chat to the signed-in account. If a different
      // account was using this provider, its chat and unsent message are
      // wiped here — they can never show up for this user.
      ai.bindUser(context.read<AuthProvider>().user?.id);
      ai.loadPlan();
      ai.loadUsage();
      // Reopen this user's last chat (no-op for Exam Lessons / already open).
      ai.restoreSession();
      // No-op unless Exam Prep pre-seeded this screen via prepareExamLesson().
      ai.beginExamLessonIfNeeded();
    });
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final pos        = _scrollCtrl.position;
    final nearBottom = pos.pixels >= pos.maxScrollExtent - _kScrollThreshold;
    final wantUp     = !nearBottom;
    if (wantUp != _userScrolledUp) {
      setState(() {
        _userScrolledUp = wantUp;
        if (!wantUp) _hasNewMessage = false; // back at bottom — clear badge
      });
    }
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _controller.dispose();
    _scrollCtrl.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  /// Scrolls to bottom once. Called only when a NEW message is appended
  /// to the list (see _MessageList.didUpdateWidget) — never on every
  /// rebuild, and never while the message content itself is re-rendering.
  ///
  /// If the user has deliberately scrolled up to read older messages,
  /// this is a no-op unless [force] is true (used when the user sends
  /// their own message, or taps the "scroll to bottom" affordance).
  void _scrollToBottomIfNeeded({bool force = false}) {
    if (!_scrollCtrl.hasClients) return;
    if (_userScrolledUp && !force) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final ai   = context.read<AiProvider>();
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    _inputFocus.unfocus();
    // The user just sent a message — always snap to bottom for it,
    // exactly like ChatGPT does when you hit send.
    setState(() {
      _userScrolledUp = false;
      _hasNewMessage  = false;
    });
    _scrollToBottomIfNeeded(force: true);
    await ai.ask(text);
    // Do NOT force-scroll again here: if the user started reading older
    // messages while the AI was responding, the new reply should only
    // auto-scroll into view if they're still near the bottom — that
    // gating now lives entirely in _MessageList.didUpdateWidget.
  }

  // Image upload is temporarily disabled — feature under development.
  void _onImageTap() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(children: [
          Icon(Icons.info_outline_rounded, color: Colors.white, size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Image upload is currently under development. '
              'Please type your question as text.',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ]),
        backgroundColor: const Color(0xFF1A3C6E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showPracticeDialog(BuildContext context) {
    final ai = context.read<AiProvider>();

    final String topic;
    if (ai.hasSessionContext) {
      topic = ai.sessionTopics.join(', ');
    } else {
      final lastAiMsg = ai.messages.lastWhere(
        (m) => !m.isUser,
        orElse: () => AiMessage(text: '', isUser: false, timestamp: DateTime.now()),
      );
      topic = lastAiMsg.subject ?? 'the topic we just discussed';
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PracticeDialog(
        topic: topic,
        isSessionBased: ai.hasSessionContext,
      ),
    );
  }

  void _showStudyNotesDialog(BuildContext context) {
    final ai = context.read<AiProvider>();

    final String topic;
    if (ai.hasSessionContext) {
      topic = ai.sessionTopics.join(', ');
    } else {
      final lastAiMsg = ai.messages.lastWhere(
        (m) => !m.isUser,
        orElse: () => AiMessage(text: '', isUser: false, timestamp: DateTime.now()),
      );
      topic = lastAiMsg.subject ?? 'the topic we just discussed';
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _StudyNotesDialog(
        topic: topic,
        isSessionBased: ai.hasSessionContext,
      ),
    );
  }

  // True only while the user is scrolled up AND a message has arrived
  // since they scrolled away from the bottom. Drives the "↓ New Message"
  // pill. Plain "scrolled up with nothing new" shows no pill at all,
  // matching ChatGPT (no nag, just lets you keep reading).
  bool _hasNewMessage = false;

  @override
  Widget build(BuildContext context) {
    final auth   = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;

    if (!auth.isLoggedIn) return _NotLoggedInView(scheme: scheme);

    return Scaffold(
      appBar: _buildAppBar(scheme),
      // On wide screens (web/desktop) keep the conversation at a readable
      // width. On phones this has no effect.
      body: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
        children: [
          _ModeBar(scheme: scheme),
          if (_showSettings) _SettingsPanel(scheme: scheme),
          Consumer<AiProvider>(
            builder: (_, ai, __) => ai.opening
                ? const LinearProgressIndicator(minHeight: 2)
                : const SizedBox.shrink(),
          ),
          Consumer<AiProvider>(
            builder: (_, ai, __) => _ChatStatusStrip(ai: ai, scheme: scheme),
          ),
          Consumer<AiProvider>(
            builder: (_, ai, __) => ai.lessonResumed
                ? _LessonResumedBanner(scheme: scheme)
                : const SizedBox.shrink(),
          ),
          Expanded(child: Stack(
            children: [
              _MessageList(
                scrollCtrl: _scrollCtrl,
                scheme: scheme,
                isUserScrolledUp: _userScrolledUp,
                onNewMessageWhileScrolledUp: () {
                  if (_hasNewMessage) return;
                  // Defer — this fires from the child's didUpdateWidget,
                  // which runs as part of this widget's own build/update
                  // pass. Calling setState() synchronously here would be
                  // a setState-during-build hazard; scheduling it for the
                  // next frame is safe and still feels instant to the user.
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && !_hasNewMessage) {
                      setState(() => _hasNewMessage = true);
                    }
                  });
                },
                onNewMessageAutoScrolled: _scrollToBottomIfNeeded,
              ),
              if (_userScrolledUp)
                Positioned(
                  right: 16,
                  bottom: 12,
                  child: _hasNewMessage
                      ? _NewMessagePill(
                          color: scheme.primary,
                          onTap: () {
                            setState(() {
                              _userScrolledUp = false;
                              _hasNewMessage  = false;
                            });
                            _scrollToBottomIfNeeded(force: true);
                          },
                        )
                      : FloatingActionButton.small(
                          heroTag: 'tutor_scroll_fab',
                          backgroundColor: scheme.primary,
                          elevation: 4,
                          onPressed: () {
                            setState(() => _userScrolledUp = false);
                            _scrollToBottomIfNeeded(force: true);
                          },
                          child: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                ),
            ],
          )),
          Consumer<AiProvider>(
            builder: (_, ai, __) => ai.error != null
                ? _ErrorBanner(error: ai.error!, scheme: scheme,
                    onDismiss: () => context.read<AiProvider>().clearError())
                : const SizedBox.shrink(),
          ),
          Consumer<AiProvider>(
            builder: (_, ai, __) => ai.examLessonAwaitingAction
                ? _ExamLessonActionBar(scheme: scheme)
                : const SizedBox.shrink(),
          ),
          _InputBar(
            controller: _controller,
            focusNode:  _inputFocus,
            onSend:     _send,
            onImageTap: _onImageTap,
            scheme:     scheme,
          ),
        ],
      ))),
    );
  }

  AppBar _buildAppBar(ColorScheme scheme) {
    return AppBar(
      title: Consumer<AiProvider>(
        builder: (_, ai, __) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ai.isExamLesson
                  ? (ai.examTopic ?? 'Exam Lesson')
                  : (ai.chatTitle ?? 'AI Tutor'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (ai.isExamLesson)
              Text(ai.examCourseTitle ?? 'Exam Prep lesson',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.white70))
            else if (ai.questionsToday > 0)
              Text('${ai.questionsToday} questions today',
                  style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
      ),
      actions: [
        // History + New chat are for the general tutor only: an Exam Lesson
        // is not a saved chat.
        Consumer<AiProvider>(
          builder: (_, ai, __) {
            if (ai.isExamLesson) return const SizedBox.shrink();
            return Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                icon: const Icon(Icons.history_rounded),
                tooltip: 'Chat history',
                onPressed: () => _showHistorySheet(context),
              ),
              IconButton(
                icon: const Icon(Icons.add_comment_outlined),
                tooltip: 'New chat',
                onPressed: (ai.loading || ai.opening)
                    ? null
                    : () => context.read<AiProvider>().newChat(),
              ),
            ]);
          },
        ),
        // One compact tools menu: explanation level, practice, study notes.
        Consumer<AiProvider>(
          builder: (_, ai, __) {
            final hasChat = ai.messages.isNotEmpty;
            return PopupMenuButton<String>(
              icon: Icon(_showSettings ? Icons.tune_rounded : Icons.tune_outlined),
              tooltip: 'Tutor tools',
              onSelected: (val) {
                switch (val) {
                  case 'settings':
                    setState(() => _showSettings = !_showSettings);
                    break;
                  case 'practice': _showPracticeDialog(context); break;
                  case 'notes':    _showStudyNotesDialog(context); break;
                  case 'new':      context.read<AiProvider>().newChat(); break;
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'settings',
                  child: ListTile(
                    leading: const Icon(Icons.school_outlined),
                    title: const Text('Explanation level'),
                    subtitle: Text(_showSettings ? 'Shown above the chat' : 'Beginner, intermediate or advanced'),
                    trailing: _showSettings ? const Icon(Icons.check_rounded) : null,
                    dense: true,
                  ),
                ),
                PopupMenuItem(
                  value: 'practice',
                  enabled: hasChat,
                  child: const ListTile(
                    leading: Icon(Icons.quiz_rounded),
                    title: Text('Practice Questions'),
                    dense: true,
                  ),
                ),
                PopupMenuItem(
                  value: 'notes',
                  enabled: hasChat,
                  child: const ListTile(
                    leading: Icon(Icons.notes_rounded),
                    title: Text('Study Notes'),
                    dense: true,
                  ),
                ),
                // In an Exam Lesson the app-bar New chat icon is hidden, so the
                // menu keeps the New Chat entry it always had (when there are
                // messages).
                if (ai.isExamLesson && hasChat)
                  const PopupMenuItem(
                    value: 'new',
                    child: ListTile(
                      leading: Icon(Icons.add_comment_outlined),
                      title: Text('New Chat'),
                      dense: true,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  void _showHistorySheet(BuildContext context) {
    context.read<AiProvider>().loadChats();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _ChatHistorySheet(),
    );
  }
}


// ── Mode Bar ──────────────────────────────────────────────────────────────────

class _ModeBar extends StatelessWidget {
  final ColorScheme scheme;
  const _ModeBar({required this.scheme});

  @override
  Widget build(BuildContext context) {
    final ai = context.watch<AiProvider>();

    if (ai.isExamLesson) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: context.semantic.warning.withOpacity(0.10),
        child: Row(
          children: [
            Icon(Icons.menu_book_rounded, size: 14, color: context.semantic.warningText),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                ai.examIsReview
                    ? 'Previously completed • reviewing again'
                    : 'Exam Lesson • teaching from scratch',
                style: TextStyle(
                    fontSize: 12, color: context.semantic.warningText, fontWeight: FontWeight.w600),
              ),
            ),
            if (ai.examLessonMarkedComplete)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.semantic.success.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('✓ Completed',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.semantic.successText)),
              ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: scheme.primary.withOpacity(0.05),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, size: 14, color: scheme.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Academic questions only • ${ai.level.name[0].toUpperCase()}${ai.level.name.substring(1)} level',
              style: TextStyle(fontSize: 12, color: scheme.primary),
            ),
          ),
          Semantics(
            button: true,
            toggled: ai.isExamPrep,
            label: 'Exam Prep mode',
            child: GestureDetector(
            onTap: () => context.read<AiProvider>().toggleExamPrep(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: ai.isExamPrep
                    ? scheme.primary
                    : scheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.school_rounded,
                      size: 14,
                      color: ai.isExamPrep ? Colors.white : scheme.primary),
                  const SizedBox(width: 4),
                  Text(
                    'Exam Prep',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ai.isExamPrep ? Colors.white : scheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }
}


// ── Exam Lesson completion bar ────────────────────────────────────────────────
//
// Shown at the end of every Exam Lesson: "Mark this topic as completed?"
// with explicit ✓ Mark Complete / Review Again actions. Marking complete
// sends an explicit callback to Exam Prep (never inferred from chat text)
// and pops back so the Daily Topics card can refresh live.

/// Shown above a lesson that was restored from the server: the student simply
/// carries on, or starts the topic over.
class _LessonResumedBanner extends StatelessWidget {
  final ColorScheme scheme;
  const _LessonResumedBanner({required this.scheme});

  Future<void> _confirmStartOver(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start this lesson over?'),
        content: const Text(
            'Your saved lesson for this topic will be deleted and the lesson '
            'will begin again from the start.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep lesson'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Start over'),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    final ai = context.read<AiProvider>();
    final ok = await ai.restartExamLesson();
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ai.error ?? 'Could not restart the lesson.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      color: scheme.primary.withOpacity(0.06),
      child: Row(
        children: [
          Icon(Icons.history_rounded, size: 16, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Continuing your saved lesson',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _confirmStartOver(context),
            child: const Text('Start over'),
          ),
        ],
      ),
    );
  }
}


class _ExamLessonActionBar extends StatefulWidget {
  final ColorScheme scheme;
  const _ExamLessonActionBar({required this.scheme});

  @override
  State<_ExamLessonActionBar> createState() => _ExamLessonActionBarState();
}

class _ExamLessonActionBarState extends State<_ExamLessonActionBar> {
  bool _justCompleted = false;

  Future<void> _onMarkComplete() async {
    final ai = context.read<AiProvider>();
    final ok = await ai.markExamTopicComplete();
    if (!mounted) return;
    if (ok) {
      setState(() => _justCompleted = true);
      await Future.delayed(const Duration(milliseconds: 700));
      if (mounted) Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ai.error ?? 'Could not save progress. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai      = context.watch<AiProvider>();
    final loading = ai.completingExamLesson;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: widget.scheme.primary.withOpacity(0.06),
        border: Border(top: BorderSide(color: widget.scheme.primary.withOpacity(0.15))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _justCompleted
                ? '✓ Nice work — marked as completed!'
                : 'Mark this topic as completed?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _justCompleted ? Colors.green : widget.scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: loading || _justCompleted
                      ? null
                      : () => context.read<AiProvider>().dismissExamLessonPrompt(),
                  child: const Text('Review Again'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: loading || _justCompleted ? null : _onMarkComplete,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  icon: loading
                      ? const SizedBox(
                          width: 14, height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check_circle_rounded, size: 16),
                  label: const Text('Mark Complete'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


// ── Settings Panel ────────────────────────────────────────────────────────────

class _SettingsPanel extends StatelessWidget {
  final ColorScheme scheme;
  const _SettingsPanel({required this.scheme});

  @override
  Widget build(BuildContext context) {
    final ai     = context.watch<AiProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFF8F9FF),
        border: Border(bottom: BorderSide(color: scheme.primary.withOpacity(0.1))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Explanation Level',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.primary)),
          const SizedBox(height: 8),
          Row(
            children: ExplanationLevel.values.map((lvl) {
              final selected = ai.level == lvl;
              final labels = {
                ExplanationLevel.beginner:     'Beginner',
                ExplanationLevel.intermediate: 'Intermediate',
                ExplanationLevel.advanced:     'Advanced',
              };
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Semantics(
                   button: true,
                   selected: selected,
                   child: GestureDetector(
                    onTap: () => context.read<AiProvider>().setLevel(lvl),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: selected ? scheme.primary : scheme.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        labels[lvl]!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : scheme.primary,
                        ),
                      ),
                    ),
                  )),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}


// ── Message List ──────────────────────────────────────────────────────────────
//
// The single scrollable parent for the entire chat. Do not nest another
// ListView/SingleChildScrollView/CustomScrollView inside any list item —
// every message bubble below renders its full content as one static
// widget tree (see AiStreamingRenderer / AiBlockRenderer), so this is the
// only scroll gesture the user ever interacts with.

class _MessageList extends StatefulWidget {
  final ScrollController scrollCtrl;
  final ColorScheme scheme;
  final bool isUserScrolledUp;
  final VoidCallback onNewMessageWhileScrolledUp;
  final VoidCallback onNewMessageAutoScrolled;
  const _MessageList({
    required this.scrollCtrl,
    required this.scheme,
    required this.isUserScrolledUp,
    required this.onNewMessageWhileScrolledUp,
    required this.onNewMessageAutoScrolled,
  });

  @override
  State<_MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<_MessageList> {
  int _lastMessageCount = 0;

  @override
  void didUpdateWidget(_MessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Trigger exactly once per NEW message — driven by message count,
    // never by content re-rendering inside an existing message. This is
    // deliberately kept out of build(): scheduling a scroll mid-build can
    // race with the user's own drag gesture and cause the jump bugs this
    // architecture replaces.
    final ai = context.read<AiProvider>();
    if (ai.messages.length != _lastMessageCount) {
      _lastMessageCount = ai.messages.length;
      if (widget.isUserScrolledUp) {
        // Never yank the viewport while the user is deliberately reading
        // older messages — just flag that something new arrived.
        widget.onNewMessageWhileScrolledUp();
      } else {
        widget.onNewMessageAutoScrolled();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai = context.watch<AiProvider>();
    if (ai.messages.isEmpty) return _EmptyState(scheme: widget.scheme);

    final totalItems = ai.messages.length + (ai.loading ? 1 : 0);

    return ListView.builder(
      controller: widget.scrollCtrl,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      cacheExtent: 500,
      // Standard platform physics (bouncing on iOS, clamping on
      // Android/desktop) is exactly what makes this feel identical to
      // ChatGPT — Flutter's default ScrollableState already cancels any
      // in-flight animateTo()/ballistic simulation the instant the user
      // touches the list, so no custom physics subclass is needed here.
      // AlwaysScrollable just guarantees drag works even when content is
      // shorter than the viewport (e.g. right after the first message).
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: totalItems,
      itemBuilder: (ctx, i) {
        if (ai.loading && i == ai.messages.length) {
          return const RepaintBoundary(child: _TypingIndicator());
        }
        return RepaintBoundary(
          child: _MessageBubble(
            key: ValueKey(
                '${ai.messages[i].timestamp.microsecondsSinceEpoch}_${ai.messages[i].isUser}'),
            message: ai.messages[i],
            scheme: widget.scheme,
          ),
        );
      },
    );
  }
}


/// The "↓ New Message" pill shown when a message has arrived while the
/// user was reading older content. Tapping it animates to the bottom —
/// it never auto-scrolls on its own.
class _NewMessagePill extends StatelessWidget {
  final Color color;
  final VoidCallback onTap;
  const _NewMessagePill({required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
      elevation: 4,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.arrow_downward_rounded, color: Colors.white, size: 15),
              SizedBox(width: 6),
              Text(
                'New Message',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ── Message Bubble ────────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final AiMessage message;
  final ColorScheme scheme;
  const _MessageBubble({super.key, required this.message, required this.scheme});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
            maxWidth: (MediaQuery.of(context).size.width * 0.82).clamp(0.0, 680.0).toDouble()),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          // A message the server has NOT saved is outlined, never shown as saved.
          border: (isUser && message.failed)
              ? Border.all(color: context.semantic.error, width: 1.5)
              : (isUser ? null : Border.all(color: scheme.primary.withOpacity(0.12))),
          // Student messages: solid blue (a lighter blue in dark mode so the
          // white text stays readable). Tutor replies: soft surface + border.
          color: isUser
              ? (isDark ? AppColors.navyLight : scheme.primary)
              : (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF0F4FF)),
          borderRadius: BorderRadius.only(
            topLeft:     const Radius.circular(16),
            topRight:    const Radius.circular(16),
            bottomLeft:  Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 4, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 12, color: scheme.primary),
                  const SizedBox(width: 4),
                  Text('CS Simplified AI',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scheme.primary)),
                  if (message.subject != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: scheme.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(message.subject!,
                          style: TextStyle(fontSize: 11, color: scheme.primary, fontWeight: FontWeight.w600)),
                    ),
                  ],
                  if (message.mode == AiMode.examPrep) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('EXAM', style: TextStyle(fontSize: 10, color: context.semantic.warningText, fontWeight: FontWeight.bold)),
                    ),
                  ],
                  if (message.mode == AiMode.examLesson) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('LESSON', style: TextStyle(fontSize: 10, color: context.semantic.warningText, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
            ],
            isUser
                ? SelectableText(
                    message.text,
                    style: const TextStyle(fontSize: 15, color: Colors.white, height: 1.5),
                  )
                : AiStreamingRenderer(
                    content: message.text,
                    isDark:  isDark,
                  ),
            if (isUser && message.failed) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 14, color: Colors.white),
                  const SizedBox(width: 4),
                  const Text('Not sent',
                      style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 10),
                  _BubbleAction(
                    label: 'Retry',
                    onTap: () => context.read<AiProvider>().retryPending(),
                  ),
                  const SizedBox(width: 10),
                  _BubbleAction(
                    label: 'Dismiss',
                    onTap: () => context.read<AiProvider>().dismissPending(),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}


// ── Typing Indicator ──────────────────────────────────────────────────────────

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();
  @override State<_TypingIndicator> createState() => _TypingIndicatorState();
}
class _TypingIndicatorState extends State<_TypingIndicator> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _anim;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(_ctrl);
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF0F4FF),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16), topRight: Radius.circular(16),
            bottomRight: Radius.circular(16), bottomLeft: Radius.circular(4),
          ),
        ),
        child: Semantics(
          liveRegion: true,
          label: 'The tutor is writing an answer',
          child: FadeTransition(
          opacity: _anim,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.auto_awesome_rounded, size: 13, color: scheme.primary),
            const SizedBox(width: 6),
            Text('AI is thinking...', style: TextStyle(fontSize: 13, color: scheme.primary, fontStyle: FontStyle.italic)),
          ]),
        )),
      ),
    );
  }
}


// ── Input Bar ─────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;
  final VoidCallback onImageTap;
  final ColorScheme scheme;

  const _InputBar({
    required this.controller,
    required this.focusNode,
    required this.onSend,
    required this.onImageTap,
    required this.scheme,
  });

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AiProvider>().loading;
    final isDark  = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, -2))],
      ),
      padding: EdgeInsets.only(left: 8, right: 12, top: 8, bottom: MediaQuery.of(context).padding.bottom + 8),
      child: Row(children: [
        // Image button — feature under development
        IconButton(
          icon: Icon(
            Icons.add_photo_alternate_outlined,
            color: Colors.grey.shade400,
          ),
          onPressed: loading ? null : onImageTap,
          tooltip: 'Image upload (coming soon)',
        ),
        Expanded(
          // Windows desktop (Phase 2, Task 7/13): Enter sends the message,
          // Shift+Enter inserts a newline. Wrapped in a Focus so the
          // physical-keyboard case can be intercepted before the TextField's
          // own newline handling runs; gated to desktop only (`kIsWeb` false
          // and defaultTargetPlatform == windows) so Android's on-screen
          // keyboard 'return' key and web's existing behavior are completely
          // unchanged — this could not be tested on a real Windows machine
          // in this environment, see the Phase 2 report.
          child: Focus(
            onKeyEvent: (node, event) {
              final isDesktop =
                  !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
              if (!isDesktop) return KeyEventResult.ignored;
              final isEnter = event.logicalKey == LogicalKeyboardKey.enter ||
                  event.logicalKey == LogicalKeyboardKey.numpadEnter;
              if (event is KeyDownEvent &&
                  isEnter &&
                  !HardwareKeyboard.instance.isShiftPressed) {
                if (!loading) onSend();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: !loading,
              maxLength: 2000,
              minLines: 1,
              maxLines: 5, // grows with the text, then scrolls inside the box
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              style: const TextStyle(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Ask a question...',
                counterText: '',
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                filled: true,
                fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF0F4FF),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        loading
            ? Container(
                width: 48, height: 48,
                decoration: BoxDecoration(color: scheme.primary.withOpacity(0.12), shape: BoxShape.circle),
                child: const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)),
              )
            : Semantics(
                button: true,
                label: 'Send message',
                child: Material(
                  color: isDark ? AppColors.navyLight : scheme.primary,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onSend,
                    child: const Padding(padding: EdgeInsets.all(13),
                        child: Icon(Icons.send_rounded, color: Colors.white, size: 22)),
                  ),
                ),
              ),
      ]),
    );
  }
}


// ── Empty State ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final ColorScheme scheme;
  const _EmptyState({required this.scheme});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const SizedBox(height: 16),
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(color: scheme.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(24)),
          child: Icon(Icons.auto_awesome_rounded, size: 40, color: scheme.primary),
        ),
        const SizedBox(height: 20),
        Text('CS Simplified AI Tutor',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: scheme.primary)),
        const SizedBox(height: 8),
        Text('Ask academic questions, solve past questions, generate practice sets, and create study notes.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant, height: 1.4)),
        const SizedBox(height: 28),
        _SuggestionChip(label: 'Explain the OSI Model', icon: Icons.layers_rounded, scheme: scheme),
        const SizedBox(height: 8),
        _SuggestionChip(label: 'What is Big O notation?', icon: Icons.functions_rounded, scheme: scheme),
        const SizedBox(height: 8),
        _SuggestionChip(label: 'Which is not an OS: Linux, Windows, Oracle, Android?', icon: Icons.quiz_rounded, scheme: scheme),
        const SizedBox(height: 8),
        _SuggestionChip(label: 'Summarize this topic: Binary Trees', icon: Icons.notes_rounded, scheme: scheme),
        const SizedBox(height: 8),
        _SuggestionChip(label: 'Explain the difference between TCP and UDP', icon: Icons.compare_arrows_rounded, scheme: scheme),
      ]),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final ColorScheme scheme;
  const _SuggestionChip({required this.label, required this.icon, required this.scheme});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.read<AiProvider>().ask(label),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: scheme.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.primary.withOpacity(0.15)),
        ),
        child: Row(children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: TextStyle(fontSize: 14, color: scheme.primary))),
          Icon(Icons.north_west_rounded, size: 14, color: scheme.primary.withOpacity(0.5)),
        ]),
      ),
    );
  }
}


// ── Error Banner ──────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String error;
  final ColorScheme scheme;
  final VoidCallback onDismiss;
  const _ErrorBanner({required this.error, required this.scheme, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.only(left: 14, right: 4, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: context.semantic.error.withOpacity(0.1), borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.semantic.error.withOpacity(0.35)),
      ),
      child: Row(children: [
        Icon(Icons.error_outline_rounded, color: context.semantic.error, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(error, style: TextStyle(fontSize: 14, color: context.semantic.errorText))),
        IconButton(
          onPressed: onDismiss,
          tooltip: 'Dismiss',
          visualDensity: VisualDensity.compact,
          icon: Icon(Icons.close_rounded, color: context.semantic.errorText, size: 20),
        ),
      ]),
    );
  }
}


// ── Practice Questions Dialog ─────────────────────────────────────────────────

class _PracticeDialog extends StatefulWidget {
  final String topic;
  final bool   isSessionBased;
  const _PracticeDialog({required this.topic, this.isSessionBased = false});
  @override State<_PracticeDialog> createState() => _PracticeDialogState();
}
class _PracticeDialogState extends State<_PracticeDialog> {
  String? _result;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  Future<void> _generate() async {
    setState(() { _loading = true; _result = null; });
    final result = await context.read<AiProvider>().generatePracticeQuestions(widget.topic);
    if (mounted) setState(() { _result = result; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Practice Questions'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isSessionBased)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: scheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 12, color: scheme.primary),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'From this session: ${widget.topic}',
                        style: TextStyle(fontSize: 11, color: scheme.primary, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            Flexible(
              child: _loading
                  ? const Center(child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ))
                  : SingleChildScrollView(
                      child: AiContentRenderer(
                        content: _result ?? 'Could not generate questions. Please try again.',
                        isDark: Theme.of(context).brightness == Brightness.dark,
                      ),
                    ),
            ),
          ],
        ),
      ),
      actions: [
        if (!_loading) TextButton(onPressed: _generate, child: const Text('Regenerate')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }
}


// ── Study Notes Dialog ────────────────────────────────────────────────────────

class _StudyNotesDialog extends StatefulWidget {
  final String topic;
  final bool   isSessionBased;
  const _StudyNotesDialog({required this.topic, this.isSessionBased = false});
  @override State<_StudyNotesDialog> createState() => _StudyNotesDialogState();
}
class _StudyNotesDialogState extends State<_StudyNotesDialog> {
  String? _result;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  Future<void> _generate() async {
    setState(() { _loading = true; _result = null; });
    final result = await context.read<AiProvider>().generateStudyNotes(widget.topic);
    if (mounted) setState(() { _result = result; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Study Notes'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isSessionBased)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: scheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.notes_rounded, size: 12, color: scheme.primary),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Summary of this session: ${widget.topic}',
                        style: TextStyle(fontSize: 11, color: scheme.primary, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            Flexible(
              child: _loading
                  ? const Center(child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ))
                  : SingleChildScrollView(
                      child: AiContentRenderer(
                        content: _result ?? 'Could not generate notes. Please try again.',
                        isDark: Theme.of(context).brightness == Brightness.dark,
                      ),
                    ),
            ),
          ],
        ),
      ),
      actions: [
        if (!_loading) TextButton(onPressed: _generate, child: const Text('Regenerate')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }
}


// ── Not Logged In ─────────────────────────────────────────────────────────────

class _NotLoggedInView extends StatelessWidget {
  final ColorScheme scheme;
  const _NotLoggedInView({required this.scheme});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Tutor')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.account_circle_rounded, size: 64, color: scheme.primary),
            const SizedBox(height: 16),
            const Text('Sign in to use AI Tutor', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('AI Tutor is available to registered students.', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Go Back')),
          ]),
        ),
      ),
    );
  }
}


// ── Persistent chats: status strip, failed-bubble action, history sheet ─────

String _relativeTime(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1)  return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24)   return '${d.inHours}h ago';
  if (d.inDays < 7)     return '${d.inDays}d ago';
  return '${t.day}/${t.month}/${t.year}';
}

/// Notices above the message list: "not being saved" and "show earlier".
class _ChatStatusStrip extends StatelessWidget {
  final AiProvider ai;
  final ColorScheme scheme;
  const _ChatStatusStrip({required this.ai, required this.scheme});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    if (ai.savingUnavailable && ai.messages.isNotEmpty && !ai.isExamLesson) {
      children.add(Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        color: context.semantic.warning.withOpacity(0.15),
        child: Row(children: [
          Icon(Icons.cloud_off_rounded, size: 16, color: context.semantic.warningText),
          const SizedBox(width: 6),
          const Expanded(
            child: Text(
              'Chat history is unavailable right now — this conversation is not being saved.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ]),
      ));
    }
    if (ai.hasEarlierMessages && !ai.isExamLesson) {
      children.add(Align(
        alignment: Alignment.center,
        child: TextButton.icon(
          onPressed: ai.loadingEarlier ? null : () => ai.loadEarlierMessages(),
          icon: ai.loadingEarlier
              ? const SizedBox(width: 14, height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.expand_less_rounded, size: 18),
          label: const Text('Show earlier messages'),
        ),
      ));
    }
    if (children.isEmpty) return const SizedBox.shrink();
    return Column(children: children);
  }
}

class _BubbleAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _BubbleAction({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
              decorationColor: Colors.white,
            ),
          ),
        ),
      );
}

class _ChatHistorySheet extends StatelessWidget {
  const _ChatHistorySheet();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (ctx, scrollCtrl) => Consumer<AiProvider>(
        builder: (ctx, ai, _) => Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(children: [
                const Expanded(
                  child: Text('Chat history',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                FilledButton.tonalIcon(
                  onPressed: (ai.loading || ai.opening)
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          context.read<AiProvider>().newChat();
                        },
                  icon: const Icon(Icons.add_comment_outlined, size: 18),
                  label: const Text('New chat'),
                ),
              ]),
            ),
            const Divider(height: 1),
            Expanded(child: _list(ctx, ai, scrollCtrl, scheme)),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, AiProvider ai, ScrollController ctrl, ColorScheme scheme) {
    if (!ai.chatsAvailable) {
      return ListView(controller: ctrl, children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Icon(Icons.cloud_off_rounded, size: 36, color: scheme.outline),
            const SizedBox(height: 12),
            Text(ai.chatsError ?? 'Chat history is unavailable right now.',
                textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => ai.loadChats(),
              child: const Text('Try again'),
            ),
          ]),
        ),
      ]);
    }

    final items = <Widget>[];
    if (ai.chatsLoading && ai.chats.isEmpty) {
      items.add(const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ));
    } else if (ai.chats.isEmpty) {
      items.add(Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          ai.chatsError ??
              'No saved chats yet.\nAsk the AI Tutor something and it will appear here automatically.',
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.outline),
        ),
      ));
    }
    for (final c in ai.chats) {
      items.add(_ChatTile(
        chat: c,
        selected: c.id == ai.chatId,
        disabled: ai.loading || ai.opening,
      ));
    }
    if (ai.chatsHasMore) {
      items.add(Center(
        child: TextButton(
          onPressed: ai.chatsLoading ? null : () => ai.loadMoreChats(),
          child: Text(ai.chatsLoading ? 'Loading…' : 'Load more'),
        ),
      ));
    }
    items.add(const Divider());
    items.add(const _EarlierQuestionsSection());
    return ListView(controller: ctrl, children: items);
  }
}

class _ChatTile extends StatelessWidget {
  final AiChatSummary chat;
  final bool selected;
  final bool disabled;
  const _ChatTile({required this.chat, required this.selected, required this.disabled});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final preview = aiPreviewText(chat.lastPreview);
    return ListTile(
      selected: selected,
      selectedTileColor: scheme.primary.withOpacity(0.08),
      leading: const Icon(Icons.chat_bubble_outline_rounded),
      title: Text(chat.title,
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: preview.isEmpty
          ? null
          : Text(preview, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(_relativeTime(chat.updatedAt),
            style: TextStyle(fontSize: 11, color: scheme.outline)),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded, size: 20),
          tooltip: 'Chat options',
          onSelected: (v) {
            if (v == 'rename') _rename(context);
            if (v == 'delete') _confirmDelete(context);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'rename',
                child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Rename'), dense: true)),
            PopupMenuItem(value: 'delete',
                child: ListTile(leading: Icon(Icons.delete_outline_rounded, color: Colors.red),
                    title: Text('Delete', style: TextStyle(color: Colors.red)), dense: true)),
          ],
        ),
      ]),
      onTap: disabled
          ? null
          : () {
              final ai = context.read<AiProvider>();
              Navigator.pop(context);
              ai.openChat(chat.id);
            },
    );
  }

  Future<void> _rename(BuildContext context) async {
    final ai = context.read<AiProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _RenameChatDialog(initial: chat.title),
    );
    if (title == null) return;
    final err = await ai.renameChat(chat.id, title);
    if (err != null) messenger.showSnackBar(SnackBar(content: Text(err)));
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ai = context.read<AiProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this chat?'),
        content: Text(
          '"${chat.title}" and all of its messages will be permanently deleted. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final err = await ai.deleteChat(chat.id);
    if (err != null) messenger.showSnackBar(SnackBar(content: Text(err)));
  }
}

class _RenameChatDialog extends StatefulWidget {
  final String initial;
  const _RenameChatDialog({required this.initial});
  @override
  State<_RenameChatDialog> createState() => _RenameChatDialogState();
}

class _RenameChatDialogState extends State<_RenameChatDialog> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit() {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    Navigator.pop(context, t);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Rename chat'),
        content: TextField(
          controller: _c,
          autofocus: true,
          maxLength: 100,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(hintText: 'Chat title'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: _submit, child: const Text('Save')),
        ],
      );
}

/// Pre-chat Q&A rows: read-only, clearly NOT conversations.
class _EarlierQuestionsSection extends StatelessWidget {
  const _EarlierQuestionsSection();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Consumer<AiProvider>(
      builder: (ctx, ai, _) => ExpansionTile(
        leading: const Icon(Icons.inbox_outlined),
        title: const Text('Earlier questions'),
        subtitle: const Text('Saved before chats existed · read-only',
            style: TextStyle(fontSize: 11)),
        onExpansionChanged: (open) {
          if (open && !ai.earlierLoaded) ai.loadEarlierQuestions();
        },
        children: [
          if (ai.earlierLoading && ai.earlierQuestions.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (ai.earlierQuestions.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(ai.earlierError ?? 'Nothing here.',
                  style: TextStyle(color: scheme.outline)),
            ),
          for (final q in ai.earlierQuestions)
            ListTile(
              dense: true,
              title: Text(q.question, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(_relativeTime(q.createdAt),
                  style: TextStyle(fontSize: 11, color: scheme.outline)),
              onTap: () => showDialog(
                context: ctx,
                builder: (_) => AlertDialog(
                  title: const Text('Earlier question'),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('You asked', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          SelectableText(q.question),
                          const SizedBox(height: 14),
                          const Text('AI answered', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          AiContentRenderer(
                            content: q.response,
                            isDark: Theme.of(ctx).brightness == Brightness.dark,
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
                  ],
                ),
              ),
            ),
          if (ai.earlierHasMore)
            Center(
              child: TextButton(
                onPressed: ai.earlierLoading ? null : () => ai.loadEarlierQuestions(more: true),
                child: Text(ai.earlierLoading ? 'Loading…' : 'Load more'),
              ),
            ),
        ],
      ),
    );
  }
}
