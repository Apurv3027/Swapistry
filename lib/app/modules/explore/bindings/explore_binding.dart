import 'package:get/get.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/skill_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../controllers/explore_controller.dart';

class ExploreBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthRepository>(() => AuthRepository(), fenix: true);
    Get.lazyPut<UserRepository>(() => UserRepository(), fenix: true);
    Get.lazyPut<SkillRepository>(() => SkillRepository(), fenix: true);
    Get.lazyPut<ExploreController>(() => ExploreController());
  }
}
