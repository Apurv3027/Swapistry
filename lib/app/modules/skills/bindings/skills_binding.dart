import 'package:get/get.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/skill_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../controllers/skills_controller.dart';

class SkillsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthRepository>(() => AuthRepository(), fenix: true);
    Get.lazyPut<UserRepository>(() => UserRepository(), fenix: true);
    Get.lazyPut<SkillRepository>(() => SkillRepository(), fenix: true);
    Get.lazyPut<SkillsController>(() => SkillsController());
  }
}
