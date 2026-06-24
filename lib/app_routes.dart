import 'package:flutter/material.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/hris/hris_dashboard_screen.dart';
import 'screens/hris/employees/employee_list_screen.dart';
import 'screens/hris/branches/branch_tree_screen.dart';
import 'screens/hris/positions/position_tree_screen.dart';
import 'screens/hris/users/user_list_screen.dart';
import 'screens/purchasing/purchasing_dashboard_screen.dart';
import 'screens/purchasing/vendors/vendor_list_screen.dart';
import 'screens/purchasing/items/item_list_screen.dart';
import 'screens/purchasing/purchase_orders/po_list_screen.dart';
import 'widgets/protected_route.dart';

class AppRoutes {
  static const String login = '/login';
  static const String dashboard = '/dashboard';
  
  // HRIS
  static const String hris = '/hris';
  static const String employees = '/employees';
  static const String branches = '/branches';
  static const String positions = '/positions';
  static const String users = '/users';

  // Purchasing
  static const String purchasing = '/purchasing';
  static const String vendors = '/vendors';
  static const String items = '/items';
  static const String purchaseOrders = '/purchase-orders';

  static Map<String, WidgetBuilder> get routes => {
        login: (context) => const LoginScreen(),
        dashboard: (context) => const ProtectedRoute(
              child: DashboardScreen(),
            ),
        hris: (context) => const ProtectedRoute(
              allowedRoles: ['superadmin', 'admin_hrd'],
              child: HrisDashboardScreen(),
            ),
        employees: (context) => const ProtectedRoute(
              allowedRoles: ['superadmin', 'admin_hrd'],
              child: EmployeeListScreen(),
            ),
        branches: (context) => const ProtectedRoute(
              allowedRoles: ['superadmin', 'admin_hrd'],
              child: BranchTreeScreen(),
            ),
        positions: (context) => const ProtectedRoute(
              allowedRoles: ['superadmin', 'admin_hrd'],
              child: PositionTreeScreen(),
            ),
        users: (context) => const ProtectedRoute(
              allowedRoles: ['superadmin'],
              child: UserListScreen(),
            ),
        purchasing: (context) => const ProtectedRoute(
              allowedRoles: ['superadmin', 'admin_purchasing'],
              child: PurchasingDashboardScreen(),
            ),
        vendors: (context) => const ProtectedRoute(
              allowedRoles: ['superadmin', 'admin_purchasing'],
              child: VendorListScreen(),
            ),
        items: (context) => const ProtectedRoute(
              allowedRoles: ['superadmin', 'admin_purchasing'],
              child: ItemListScreen(),
            ),
        purchaseOrders: (context) => const ProtectedRoute(
              child: PurchaseOrderListScreen(),
            ),
      };
}
