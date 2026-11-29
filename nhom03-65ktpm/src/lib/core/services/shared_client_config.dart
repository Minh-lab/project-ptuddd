/// Public client settings for the team's Supabase project.
class SharedClientConfig {
  const SharedClientConfig();

  String get supabaseUrl => const String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://hxzimpvamyzyqdhkxexl.supabase.co',
  );

  String get supabasePublishableKey => const String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_fdP0zfWL62hKt45nIPQ_lQ_BiSVgz4i',
  );

  String get aiEndpoint =>
      Uri.parse(supabaseUrl)
          .resolve('/functions/v1/summarize-note-supabase')
          .toString();
}
