import '../../../core/config.dart';
import '../../auth/domain/auth.dart';
import 'progress.dart';

abstract interface class LearningRepository {
  Future<Result<Dashboard>> load(Account user);
  Future<Result<Dashboard>> record(Account user, Activity event);
}
