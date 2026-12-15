import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_session.dart';

const _supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://hfaqcwmnzexblirlqhzv.supabase.co',
);
const _supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_9f7GxdReZB3YM-rj1_SKKw_q3ZCNFIa',
);
bool isSupabaseInitialized = false;

Future<void> initializeSupabase() async {
  if (_supabaseUrl.isEmpty || _supabasePublishableKey.isEmpty) {
    throw StateError(
      'Supabase is not configured. Run the app with '
      '--dart-define=SUPABASE_URL=... and '
      '--dart-define=SUPABASE_PUBLISHABLE_KEY=....',
    );
  }

  await Supabase.initialize(
    url: _supabaseUrl,
    publishableKey: _supabasePublishableKey,
  );
  isSupabaseInitialized = true;
  AuthSession.instance.initialize();
}
