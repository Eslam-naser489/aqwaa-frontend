import 'models.dart';
import 'rules.dart';

abstract interface class CommunityRepository {
  CommunityCatalog get catalog;
  CommunityView view(Eligibility eligibility);
  Future<bool> submit(Eligibility eligibility, ActionRequest request);
}
