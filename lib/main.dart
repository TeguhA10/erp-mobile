import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

// State providers
import 'providers/auth_provider.dart';

// Constants
import 'constants/colors.dart';

// Screens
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
import 'widgets/custom_loader.dart';
import 'widgets/protected_route.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Indonesian date formatting locales
  await initializeDateFormatting('id_ID', null);
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp(
        title: 'PT. Anyar Retail Group ERP',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            primary: AppColors.primary,
            secondary: AppColors.teal,
            background: AppColors.slate50,
          ),
          textTheme: GoogleFonts.outfitTextTheme(
            Theme.of(context).textTheme,
          ),
          appBarTheme: const AppBarTheme(
            centerTitle: false,
            elevation: 0,
          ),
        ),
        // Session routing wrapper
        home: const AuthWrapper(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/dashboard': (context) => const ProtectedRoute(
            child: DashboardScreen(),
          ),

          // HRIS Routes — allowedRoles: ['superadmin', 'admin_hrd']
          '/hris': (context) => const ProtectedRoute(
            allowedRoles: ['superadmin', 'admin_hrd'],
            child: HrisDashboardScreen(),
          ),
          '/employees': (context) => const ProtectedRoute(
            allowedRoles: ['superadmin', 'admin_hrd'],
            child: EmployeeListScreen(),
          ),
          '/branches': (context) => const ProtectedRoute(
            allowedRoles: ['superadmin', 'admin_hrd'],
            child: BranchTreeScreen(),
          ),
          '/positions': (context) => const ProtectedRoute(
            allowedRoles: ['superadmin', 'admin_hrd'],
            child: PositionTreeScreen(),
          ),
          // Users — allowedRoles: ['superadmin'] only
          '/users': (context) => const ProtectedRoute(
            allowedRoles: ['superadmin'],
            child: UserListScreen(),
          ),

          // Purchasing Routes
          // Dashboard, Vendors, Items — allowedRoles: ['superadmin', 'admin_purchasing']
          '/purchasing': (context) => const ProtectedRoute(
            allowedRoles: ['superadmin', 'admin_purchasing'],
            child: PurchasingDashboardScreen(),
          ),
          '/vendors': (context) => const ProtectedRoute(
            allowedRoles: ['superadmin', 'admin_purchasing'],
            child: VendorListScreen(),
          ),
          '/items': (context) => const ProtectedRoute(
            allowedRoles: ['superadmin', 'admin_purchasing'],
            child: ItemListScreen(),
          ),
          // Purchase Orders — no role restriction (all authenticated users)
          '/purchase-orders': (context) => const ProtectedRoute(
            child: PurchaseOrderListScreen(),
          ),
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (authProvider.isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.business, color: AppColors.primary, size: 48),
              SizedBox(height: 16),
              Text(
                'Menginisialisasi Sesi ERP...',
                style: TextStyle(
                  color: AppColors.slate500,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 24),
              CustomLoader(size: 30),
            ],
          ),
        ),
      );
    }

    if (authProvider.isAuthenticated) {
      return const DashboardScreen();
    } else {
      return const LoginScreen();
    }
  }
}
