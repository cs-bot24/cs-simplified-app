import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/level_model.dart';
import '../../providers/academic_provider.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/error_view.dart';
import 'semesters_screen.dart';
import '../request/request_material_screen.dart';
import '../lecturer/ai_lecturer_screen.dart';
import '../../widgets/requires_internet_view.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_empty_state.dart';
import '../../theme/app_tokens.dart';

class LevelsScreen extends StatefulWidget {
  final LevelModel level;
  const LevelsScreen({super.key, required this.level});
  @override State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        context.read<AcademicProvider>().fetchSemesters(widget.level.id));
  }

  Future<void> _showActions() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.school_rounded),
              title: const Text('AI Lecturer'),
              subtitle: const Text('Get a lesson on any topic'),
              onTap: () => Navigator.pop(ctx, 'lecturer'),
            ),
            ListTile(
              leading: const Icon(Icons.add_comment_outlined),
              title: const Text('Request Material'),
              subtitle: const Text('Ask for a past question or note'),
              onTap: () => Navigator.pop(ctx, 'request'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'lecturer') {
      requireInternet(context,
          featureName: 'AI Lecturer',
          onProceed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => const AiLecturerScreen())));
    } else {
      requireInternet(context,
          featureName: 'Request Material',
          onProceed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => const RequestMaterialScreen())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AcademicProvider>();
    return Scaffold(
      // One compact button; the two actions live in a small menu.
      floatingActionButton: FloatingActionButton(
        heroTag: 'levels_actions_fab',
        tooltip: 'AI Lecturer and Request Material',
        onPressed: _showActions,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
      appBar: AppBar(title: Text('${widget.level.emoji} ${widget.level.levelName}')),
      body: a.loading ? const LoadingView()
          : a.error != null ? ErrorView(message: a.error!,
              onRetry: () => context.read<AcademicProvider>().fetchSemesters(widget.level.id))
          : a.semesters.isEmpty
              ? const AppEmptyState(
                  icon: Icons.calendar_today_rounded,
                  title: 'No semesters yet',
                  message: 'Semesters for this level will appear here once they are added.')
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 88), // room for the button
                  itemCount: a.semesters.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) {
                    final sem = a.semesters[i];
                    return AppCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.calendar_today_rounded,
                              color: Theme.of(context).colorScheme.primary, size: 20),
                        ),
                        title: Text(sem.semesterName,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                        onTap: () => Navigator.push(ctx, MaterialPageRoute(
                            builder: (_) => SemestersScreen(
                            semester: sem,
                            levelName: '${widget.level.emoji} ${widget.level.levelName}'.trim()))),
                      ),
                    );
                  },
                ),
    );
  }
}
