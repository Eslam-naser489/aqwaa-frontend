import 'package:dio/dio.dart';

import '../domain/online.dart';

class AssessmentApi implements AssessmentRepository {
  final Dio client;
  const AssessmentApi(this.client);

  Future<List<T>> _pages<T>(String path, T Function(RecordData) parse) async {
    final rows = <T>[];
    while (true) {
      final page = (await client.get<List>(
        path,
        queryParameters: {'skip': rows.length, 'take': 50},
      )).data!;
      rows.addAll(page.cast<RecordData>().map(parse));
      if (page.length < 50) return rows;
    }
  }

  @override
  Future<List<OnlineTask>> tasks() => _pages('sample-tasks', OnlineTask.from);
  @override
  Future<List<Attempt>> results() => _pages('sample-results', Attempt.from);
  @override
  Future<void> create(RecordData task) async {
    await client.post('sample-tasks', data: task);
  }

  @override
  Future<void> change(String id, String state) async {
    await client.put('sample-tasks/$id/mode/$state');
  }

  @override
  Future<List<RecordData>> preview(String id) async =>
      (await client.get<List>('sample-tasks/$id/inspect')).data!
          .cast<RecordData>();
  @override
  Future<Attempt> start(String id) async => Attempt.from(
    (await client.post<RecordData>('sample-tasks/$id/enter')).data!,
  );
  @override
  Future<Attempt> answer(
    Attempt attempt,
    List<String> answers,
    bool submit,
  ) async => Attempt.from(
    (await client.put<RecordData>(
      'sample-results/${attempt.id}',
      data: {'answers': answers, 'submit': submit, 'version': attempt.version},
    )).data!,
  );
  @override
  Future<Attempt> review(String id) async =>
      Attempt.from((await client.get<RecordData>('sample-results/$id')).data!);
  @override
  Future<void> grade(Attempt attempt, int grade, String feedback) async {
    await client.put(
      'sample-results/${attempt.id}/mark',
      data: {'grade': grade, 'feedback': feedback, 'version': attempt.version},
    );
  }
}
