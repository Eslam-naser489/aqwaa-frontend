import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../campus.dart';
import '../../learning/presentation/common.dart';
import '../domain/notices.dart';

class NotificationPage extends StatelessWidget {
  final Campus campus;
  const NotificationPage(this.campus, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inbox = campus.notices;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Section(t.notifications),
        SwitchListTile(
          title: Text(t.notifyOpt),
          value: inbox.enabled,
          onChanged: (v) => campus.update(inbox.setEnabled(v)),
        ),
        if (inbox.unread > 0)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: () => campus.update(inbox.markRead()),
              icon: const Icon(Icons.done_all),
              label: Text(t.readAll),
            ),
          ),
        if (inbox.items.isEmpty) Text(t.noItems),
        for (final item in inbox.items)
          Panel(
            onTap: () async {
              await campus.update(inbox.markRead(id: item.id));
              if (context.mounted) context.push('/student/${item.target.name}');
            },
            child: Row(
              spacing: 14,
              children: [
                CircleAvatar(
                  backgroundColor: navy,
                  foregroundColor: gold,
                  child: Icon(switch (item.target) {
                    NoticeTarget.live => Icons.videocam_outlined,
                    NoticeTarget.progress => Icons.insights,
                    NoticeTarget.rewards => Icons.card_giftcard,
                  }),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.label(item.title),
                        style: TextStyle(
                          fontWeight: inbox.seen(item.id)
                              ? FontWeight.normal
                              : FontWeight.bold,
                        ),
                      ),
                      Text(
                        inbox.seen(item.id) ? t.readNotice : t.unreadNotice,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              ],
            ),
          ),
      ],
    );
  }
}

class NoticeBell extends ConsumerWidget {
  final CampusKey account;
  const NoticeBell(this.account, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campus = ref.watch(campusProvider(account)).value;
    const icon = Icon(Icons.notifications_outlined);
    return IconButton(
      tooltip: context.t.notifications,
      onPressed: () => context.push('/student/notifications'),
      icon: campus == null
          ? icon
          : ListenableBuilder(
              listenable: campus,
              builder: (_, _) => Badge(
                isLabelVisible:
                    campus.notices.enabled && campus.notices.unread > 0,
                backgroundColor: gold,
                child: icon,
              ),
            ),
    );
  }
}
