import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'providers/auth_provider.dart';

/// Global provider list for MultiProvider in [MyApp]
List<SingleChildWidget> get appProviders => [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
    ];
