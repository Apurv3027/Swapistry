import 'package:get/get.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/swap_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../controllers/sessions_controller.dart';

class SessionsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthRepository>(() => AuthRepository(), fenix: true);
    Get.lazyPut<UserRepository>(() => UserRepository(), fenix: true);
    Get.lazyPut<SwapRepository>(() => SwapRepository(), fenix: true);
    Get.lazyPut<SessionRepository>(() => SessionRepository(), fenix: true);
    Get.lazyPut<SessionsController>(() => SessionsController());
  }
}
