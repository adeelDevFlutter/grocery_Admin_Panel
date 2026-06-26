import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/modules/auth/auth_controller.dart';
import 'package:grocery_admin/modules/auth/login_view.dart';
import 'package:grocery_admin/modules/dashboard/dashboard_view.dart';
import 'package:grocery_admin/modules/orders/orders_controller.dart';
import 'package:grocery_admin/modules/orders/orders_view.dart';
import 'package:grocery_admin/modules/products/products_controller.dart';
import 'package:grocery_admin/modules/products/products_view.dart';

void main() {
  // Register controllers globally before app starts
  Get.put(AuthController(), permanent: true);
  Get.put(OrdersController(), permanent: true);
  Get.put(ProductsController(), permanent: true);

  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Grocery Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Inter',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4CAF50),
        ),
        useMaterial3: true,
      ),
      initialRoute: '/login',
      getPages: [
        GetPage(
          name: '/login',
          page: () => const LoginView(),
        ),
        GetPage(
          name: '/dashboard',
          page: () => const DashboardView(),
          middlewares: [_AuthMiddleware()],
        ),
        GetPage(
          name: '/products',
          page: () => const ProductsView(),
          middlewares: [_AuthMiddleware()],
        ),
        GetPage(
          name: '/orders',
          page: () => const OrdersView(),
          middlewares: [_AuthMiddleware()],
        ),
      ],
    );
  }
}

// Redirect to login if not authenticated
class _AuthMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final auth = Get.find<AuthController>();
    if (!auth.isLoggedIn.value) {
      return const RouteSettings(name: '/login');
    }
    return null;
  }
}
