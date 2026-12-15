import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/crust_app.dart';
import 'core/supabase/supabase_config.dart';
import 'features/admin/data/admin_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeSupabase();
  await AdminStore.instance.initialize();
  runApp(const ProviderScope(child: CrustApp()));
}
