/// Supabase connection settings for the live Village Asset Map backend.
///
/// The defaults below point at the project database. They can still be
/// overridden at build time without editing source:
///
/// ```bash
/// flutter run -d chrome \
///   --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
/// ```
///
/// If the backend is unreachable or its tables are empty, the app falls back to
/// the local seed registry so the interface never breaks.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wsdcebiobrgehhpnhlyu.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndzZGNlYmlvYnJnZWhocG5obHl1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTQ1Nzg2MzQsImV4cCI6MjExMDE1NDYzNH0.mLYs5e4s5-na6kyUsU9nNNXCIVlehHBZxAwAgmdrXxo',
  );

  static bool get isConfigured =>
      url.trim().isNotEmpty && anonKey.trim().isNotEmpty;

  /// Storage bucket used for citizen grievance photos.
  static const String grievanceBucket = 'grievance-photos';
}
