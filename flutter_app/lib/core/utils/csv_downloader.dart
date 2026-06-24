// Conditional export: web uses dart:html, all other platforms use stub.
export 'csv_downloader_stub.dart'
    if (dart.library.html) 'csv_downloader_web.dart';
