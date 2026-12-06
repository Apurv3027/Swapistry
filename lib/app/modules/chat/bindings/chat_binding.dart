import 'package:get/get.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/swap_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/services/cloudinary_service.dart';
import '../controllers/chat_list_controller.dart';
import '../controllers/chat_room_controller.dart';

class ChatListBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthRepository>(() => AuthRepository(), fenix: true);
    Get.lazyPut<UserRepository>(() => UserRepository(), fenix: true);
    Get.lazyPut<ChatRepository>(() => ChatRepository(), fenix: true);
    Get.lazyPut<ChatListController>(() => ChatListController());
  }
}

class ChatRoomBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthRepository>(() => AuthRepository(), fenix: true);
    Get.lazyPut<UserRepository>(() => UserRepository(), fenix: true);
    Get.lazyPut<ChatRepository>(() => ChatRepository(), fenix: true);
    Get.lazyPut<SwapRepository>(() => SwapRepository(), fenix: true);
    Get.lazyPut<CloudinaryService>(() => CloudinaryService(), fenix: true);
    Get.lazyPut<ChatRoomController>(() => ChatRoomController());
  }
}
