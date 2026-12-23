// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:grocery_admin/modules/auth/auth_controller.dart';
// import 'package:grocery_admin/modules/auth/login_view.dart';
// import 'package:grocery_admin/modules/dashboard/dashboard_view.dart';
// import 'package:grocery_admin/modules/dashboard/message_controller.dart';
// import 'package:grocery_admin/modules/orders/orders_controller.dart';
// import 'package:grocery_admin/modules/orders/orders_view.dart';
// import 'package:grocery_admin/modules/products/products_controller.dart';
// import 'package:grocery_admin/modules/products/products_view.dart';

// void main() {
//   // Register controllers globally before app starts
//   Get.put(AuthController(), permanent: true);
//   Get.put(OrdersController(), permanent: true);
//   Get.put(ProductsController(), permanent: true);
//   Get.put(MessagesController(), permanent: true);

//   runApp(const AdminApp());
// }

// class AdminApp extends StatelessWidget {
//   const AdminApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return GetMaterialApp(
//       title: 'Grocery Admin',
//       debugShowCheckedModeBanner: false,
//       theme: ThemeData(
//         fontFamily: 'Inter',
//         colorScheme: ColorScheme.fromSeed(
//           seedColor: const Color(0xFF4CAF50),
//         ),
//         useMaterial3: true,
//       ),
//       initialRoute: '/login',
//       getPages: [
//         GetPage(
//           name: '/login',
//           page: () => const LoginView(),
//         ),
//         GetPage(
//           name: '/dashboard',
//           page: () => const DashboardView(),
//           middlewares: [_AuthMiddleware()],
//         ),
//         GetPage(
//           name: '/products',
//           page: () => const ProductsView(),
//           middlewares: [_AuthMiddleware()],
//         ),
//         GetPage(
//           name: '/orders',
//           page: () => const OrdersView(),
//           middlewares: [_AuthMiddleware()],
//         ),
//       ],
//     );
//   }
// }

// // Redirect to login if not authenticated
// class _AuthMiddleware extends GetMiddleware {
//   @override
//   RouteSettings? redirect(String? route) {
//     final auth = Get.find<AuthController>();
//     if (!auth.isLoggedIn.value) {
//       return const RouteSettings(name: '/login');
//     }
//     return null;
//   }
// }


import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/firebase_options.dart';
import 'package:grocery_admin/modules/auth/auth_controller.dart';
import 'package:grocery_admin/modules/auth/login_view.dart';
import 'package:grocery_admin/modules/dashboard/dashboard_view.dart';
import 'package:grocery_admin/modules/dashboard/message_controller.dart';
import 'package:grocery_admin/modules/dashboard/message_view.dart';
import 'package:grocery_admin/modules/orders/orders_controller.dart';
import 'package:grocery_admin/modules/orders/orders_view.dart';
import 'package:grocery_admin/modules/products/products_controller.dart';
import 'package:grocery_admin/modules/products/products_view.dart';
import 'package:grocery_admin/modules/reviews/reviews_controller.dart';
import 'package:grocery_admin/modules/reviews/reviews_view.dart';
import 'package:grocery_admin/modules/banners/banners_controller.dart';
import 'package:grocery_admin/modules/banners/banners_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize Firebase FIRST — required for web, safe for all platforms
 await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);

  // ✅ NOW safe to register controllers that touch Firestore
  //
  // REMEMBER ME: pehle AuthController banao aur save
  // shuda session restore karo (refresh/revisit par
  // dobara login na karna pare), PHIR baqi controllers.
  // Orders/reviews controllers session ho to hi onInit
  // mein fresh load karte hain; session na ho to guest
  // fetch/cache bilkul nahi hota — manual login par
  // AuthController cache saaf kar ke force-reload karta
  // hai, taaki purani guest list admin list na lage.
  final auth = Get.put(AuthController(), permanent: true);
  await auth.restoreSession();

  Get.put(OrdersController(), permanent: true);
  Get.put(ProductsController(), permanent: true);
  Get.put(MessagesController(), permanent: true);
  Get.put(ReviewsController(), permanent: true);
  Get.put(BannersController(), permanent: true);

  runApp(AdminApp(
    initialRoute: auth.isLoggedIn.value ? '/dashboard' : '/login',
  ));
}

class AdminApp extends StatelessWidget {
  final String initialRoute;
  const AdminApp({super.key, this.initialRoute = '/login'});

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
      initialRoute: initialRoute,
      getPages: [
        GetPage(name: '/login',     page: () => const LoginView()),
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
        GetPage(
          name: '/reviews',
          page: () => const ReviewsView(),
          middlewares: [_AuthMiddleware()],
        ),
        GetPage(
          name: '/banners',
          page: () => const BannersView(),
          middlewares: [_AuthMiddleware()],
        ),
        GetPage(
          name: '/messages',
          page: () => const MessagesView(),   // if you have it
          middlewares: [_AuthMiddleware()],
        ),
      ],
    );
  }
}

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