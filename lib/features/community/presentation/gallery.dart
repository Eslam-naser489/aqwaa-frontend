import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../learning/presentation/common.dart';
import 'controller.dart';
import '../domain/models.dart';

class ProjectGallery extends ConsumerStatefulWidget {
  const ProjectGallery({super.key});
  @override
  ConsumerState<ProjectGallery> createState() => _GalleryState();
}

class _GalleryState extends ConsumerState<ProjectGallery> {
  Track? track;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: Text(t.gallery),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: ref
                .watch(communityProvider)
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => TextButton(
                    onPressed: () => ref.invalidate(communityProvider),
                    child: Text(t.retry),
                  ),
                  data: (repo) {
                    final list = repo.catalog.gallery.where(
                      (p) => track == null || p.track == track,
                    );
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        spacing: 18,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final item in <Track?>[
                                null,
                                ...Track.values,
                              ])
                                ChoiceChip(
                                  label: Text(
                                    item == null ? t.all : context.track(item),
                                  ),
                                  selected: item == track,
                                  onSelected: (_) =>
                                      setState(() => track = item),
                                ),
                            ],
                          ),
                          if (list.isEmpty) Text(t.notFound),
                          Tiles([
                            for (final p in list)
                              Panel(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: 12,
                                  children: [
                                    Container(
                                      height: 116,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [ink, navy],
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        projectIcon(p),
                                        size: 54,
                                        color: gold,
                                      ),
                                    ),
                                    Text(
                                      context.label(p.title),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    Text(p.author),
                                    Text(context.track(p.track)),
                                    OutlinedButton(
                                      onPressed: () => showDialog<void>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: Text(context.label(p.title)),
                                          scrollable: true,
                                          content: ProjectPreview(p),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx),
                                              child: Text(t.back),
                                            ),
                                          ],
                                        ),
                                      ),
                                      child: Text(t.viewProject),
                                    ),
                                  ],
                                ),
                              ),
                          ]),
                        ],
                      ),
                    );
                  },
                ),
          ),
        ),
      ),
    );
  }
}

IconData projectIcon(Project project) => switch (project.id) {
  'p0' => Icons.calendar_month_outlined,
  'p1' => Icons.train_outlined,
  'p2' => Icons.flight_takeoff_rounded,
  'p3' => Icons.forum_outlined,
  'p4' => Icons.local_library_outlined,
  'p5' => Icons.pie_chart_outline,
  _ => symbols[project.track.index],
};

class ProjectPreview extends StatefulWidget {
  final Project project;
  const ProjectPreview(this.project, {super.key});
  @override
  State<ProjectPreview> createState() => _ProjectPreviewState();
}

class _ProjectPreviewState extends State<ProjectPreview> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final p = widget.project;
    return SizedBox(
      width: 360,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 14,
        children: [
          Text(context.label(p.description)),
          if (p.samples.isNotEmpty) ...[
            Panel(
              dark: true,
              child: Column(
                spacing: 12,
                children: [
                  if (p.id == 'p5')
                    SizedBox.square(
                      dimension: 56,
                      child: CircularProgressIndicator(
                        value: (index + 1) / 4,
                        strokeWidth: 12,
                        color: gold,
                        backgroundColor: ink,
                      ),
                    )
                  else
                    Icon(projectIcon(p), size: 46, color: gold),
                  Text(
                    context.label(p.samples[index]),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: context.t.back,
                  onPressed: index == 0 ? null : () => setState(() => index--),
                  icon: const Icon(Icons.arrow_back),
                ),
                Text('${index + 1} / ${p.samples.length}'),
                IconButton(
                  tooltip: context.t.next,
                  onPressed: index == p.samples.length - 1
                      ? null
                      : () => setState(() => index++),
                  icon: const Icon(Icons.arrow_forward),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
