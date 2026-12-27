import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../l10n/strings.dart';
import 'session.dart';

class Brand extends StatelessWidget {
  final bool large;
  const Brand({super.key, this.large = false});
  @override
  Widget build(BuildContext context) {
    final mark = Container(
      padding: EdgeInsets.all(large ? 26 : 9),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: gold, width: 1.6),
        color: ink,
      ),
      child: Icon(Icons.school_rounded, size: large ? 82 : 34, color: gold),
    );
    final name = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'AQWAA',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: large ? 44 : 25,
            letterSpacing: 3,
            height: 1.25,
          ),
        ),
        Text(
          'ACADEMY',
          style: TextStyle(
            color: gold,
            fontWeight: FontWeight.w700,
            fontSize: large ? 20 : 12,
            letterSpacing: large ? 6 : 3,
          ),
        ),
      ],
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Flex(
        direction: large ? Axis.vertical : Axis.horizontal,
        mainAxisSize: MainAxisSize.min,
        spacing: large ? 22 : 12,
        children: [mark, name],
      ),
    );
  }
}

class AcademyFrame extends StatelessWidget {
  final Session session;
  final Widget child;
  const AcademyFrame(this.session, {super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final settings = IconButton(
      tooltip: t.settings,
      color: wide ? null : Colors.white,
      icon: const Icon(Icons.tune_rounded),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(t.settings, style: Theme.of(context).textTheme.titleLarge),
              ListTile(
                leading: const Icon(Icons.translate),
                title: Text(t.language),
                onTap: () {
                  Navigator.pop(ctx);
                  session.language();
                },
              ),
              SwitchListTile(
                title: Text(t.dark),
                value: session.dark,
                onChanged: (_) {
                  Navigator.pop(ctx);
                  session.theme();
                },
              ),
            ],
          ),
        ),
      ),
    );
    final card = Container(
      constraints: const BoxConstraints(maxWidth: 490),
      padding: EdgeInsets.all(wide ? 36 : 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Theme.of(context).colorScheme.surface,
        boxShadow: const [
          BoxShadow(
            color: Color(0x100b1d3a),
            blurRadius: 32,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
    return Scaffold(
      body: Stack(
        children: [
          if (!wide) Container(height: 210, color: navy),
          SafeArea(
            child: Row(
              children: [
                if (wide)
                  Expanded(
                    flex: 4,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [navy, ink],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              const Brand(large: true),
                              const SizedBox(height: 28),
                              Text(
                                t.slogan,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 42),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                spacing: 22,
                                children: [
                                  for (final i in [
                                    Icons.menu_book,
                                    Icons.code,
                                    Icons.language,
                                    Icons.work_outline,
                                  ])
                                    Icon(i, color: gold, size: 27),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  flex: 6,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            if (!wide) const Brand(),
                            const Spacer(),
                            settings,
                          ],
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                            child: card,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (session.busy) ...[
            const ModalBarrier(dismissible: false),
            const LinearProgressIndicator(color: gold),
          ],
        ],
      ),
    );
  }
}

class Heading extends StatelessWidget {
  final String title;
  const Heading(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Text(
    title,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.headlineSmall
        ?.copyWith(fontWeight: FontWeight.w800),
  );
}
