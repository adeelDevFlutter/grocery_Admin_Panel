import 'package:get/get.dart';
import 'package:grocery_admin/core/constants/app_constants.dart';

class AuthController extends GetxController {
  final RxBool isLoggedIn = false.obs;
  final RxString error    = ''.obs;
  final RxBool  loading   = false.obs;

  Future<bool> login(String email, String password) async {
    loading.value = true;
    error.value   = '';

    await Future.delayed(const Duration(milliseconds: 400));

    if (email.trim() == AppConstants.adminEmail &&
        password == AppConstants.adminPassword) {
      isLoggedIn.value = true;
      loading.value    = false;
      return true;
    }

    error.value   = 'Invalid email or password';
    loading.value = false;
    return false;
  }

  void logout() {
    isLoggedIn.value = false;
  }
}
