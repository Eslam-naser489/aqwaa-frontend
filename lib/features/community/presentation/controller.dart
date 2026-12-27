import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../campus.dart';
import '../../auth/domain/auth.dart';
import '../../learning/domain/progress.dart';
import '../../learning/presentation/common.dart';
import '../domain/repository.dart';
import '../domain/rules.dart';
import '../data/mock_community.dart';

final communityProvider = FutureProvider<CommunityRepository>((ref) {
  return MockCommunityRepository.load();
});

class CommunityController extends ChangeNotifier {
  final CommunityRepository repo;
  CommunityController(this.repo);
  bool busy = false, closed = false;
  Future<bool> send(Eligibility eligibility, ActionRequest request) async {
    if (busy || closed) return false;
    busy = true;
    try {
      return await repo.submit(eligibility, request);
    } catch (_) {
      return false;
    } finally {
      busy = false;
      if (!closed) notifyListeners();
    }
  }

  @override
  void dispose() {
    closed = true;
    super.dispose();
  }
}

final controllerProvider =
    Provider.family<CommunityController, CommunityRepository>((ref, repo) {
      final c = CommunityController(repo);
      ref.onDispose(c.dispose);
      return c;
    });
typedef SubmitAction = Future<bool> Function(ActionRequest);

class CommunitySurface extends ConsumerWidget {
  final Account user;
  final Dashboard learning;
  final Widget Function(CommunityView, SubmitAction) builder;
  const CommunitySurface(this.user, this.learning, this.builder, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = campusProvider((
      email: user.email,
      catalog: learning.catalog,
    ));
    final campus = ref.watch(source);
    final repository = ref.watch(communityProvider);
    if (campus.hasError || repository.hasError) {
      return Column(
        children: [
          Text(context.t.failure),
          OutlinedButton(
            onPressed: () {
              if (campus.hasError) ref.invalidate(source);
              if (repository.hasError) ref.invalidate(communityProvider);
            },
            child: Text(context.t.retry),
          ),
        ],
      );
    }
    if (!campus.hasValue || !repository.hasValue) {
      return const LinearProgressIndicator();
    }
    final controller = ref.watch(controllerProvider(repository.requireValue));
    final eligibility = Eligibility(
      user,
      learning,
      campus.requireValue.live.sessions,
    );
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) =>
          builder(controller.repo.view(eligibility), (action) async {
            final ok = await controller.send(eligibility, action);
            if (!ok && context.mounted) {
              final t = context.t;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    action is AcceptInvite
                        ? t.codeError
                        : action is Answer
                        ? t.again
                        : t.unavailableAction,
                  ),
                ),
              );
            }
            return ok;
          }),
    );
  }
}
