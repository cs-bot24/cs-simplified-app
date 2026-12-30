import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/semester_model.dart';
import '../../providers/academic_provider.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/error_view.dart';
import 'courses_screen.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/breadcrumb_bar.dart';

class SemestersScreen extends StatefulWidget {
  final SemesterModel semester;
  /// Optional: shown in the location trail (Level › Semester).
  final String? levelName;
  const SemestersScreen({super.key, required this.semester, this.levelName});
  @override State<SemestersScreen> createState() => _SemestersScreenState();
}

class _SemestersScreenState extends State<SemestersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        context.read<AcademicProvider>().fetchCourses(widget.semester.id));
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AcademicProvider>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.semester.semesterName)),
      body: Column(children: [
        if (widget.levelName != null)
          BreadcrumbBar(items: [widget.levelName!, widget.semester.semesterName]),
        Expanded(child: _content(a, scheme)),
      ]),
    );
  }

  Widget _content(AcademicProvider a, ColorScheme scheme) {
    return a.loading ? const LoadingView()
        : (a.courses.isEmpty && a.error != null)
            ? ErrorView(message: a.error!,
                onRetry: () => context.read<AcademicProvider>().fetchCourses(widget.semester.id))
        : a.courses.isEmpty
            ? const AppEmptyState(
                icon: Icons.book_outlined,
                title: 'No courses yet',
                message: 'Courses for this semester will appear here once they are added.')
            : ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: a.courses.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) {
                  final c = a.courses[i];
                  return AppCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: scheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.book_outlined,
                            color: scheme.primary, size: 20),
                      ),
                      title: Text(c.courseCode,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: c.courseTitle.isNotEmpty
                          ? Text(c.courseTitle,
                              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant))
                          : null,
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                      onTap: () => Navigator.push(ctx, MaterialPageRoute(
                          builder: (_) => CoursesScreen(
                              course: c,
                              trail: [
                                if (widget.levelName != null) widget.levelName!,
                                widget.semester.semesterName,
                              ]))),
                    ),
                  );
                },
              );
  }
}
