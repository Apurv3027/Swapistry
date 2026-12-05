import 'package:get/get.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/skill_repository.dart';
import '../../../data/repositories/swap_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../chat/controllers/chat_list_controller.dart';
import '../../explore/controllers/explore_controller.dart';
import '../../matches/controllers/matches_controller.dart';
import '../controllers/dashboard_controller.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthRepository>(() => AuthRepository(), fenix: true);
    Get.lazyPut<UserRepository>(() => UserRepository(), fenix: true);
    Get.lazyPut<SkillRepository>(() => SkillRepository(), fenix: true);
    Get.lazyPut<SwapRepository>(() => SwapRepository(), fenix: true);
    Get.lazyPut<ChatRepository>(() => ChatRepository(), fenix: true);
    Get.lazyPut<DashboardController>(() => DashboardController());
    Get.lazyPut<ExploreController>(() => ExploreController());
    Get.lazyPut<MatchesController>(() => MatchesController());
    Get.lazyPut<ChatListController>(() => ChatListController());
  }
}
