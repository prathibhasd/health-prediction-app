// Conditional export: uses dart:html on web, no-op stub everywhere else.
export 'web_title_stub.dart'
    if (dart.library.html) 'web_title_web.dart';
