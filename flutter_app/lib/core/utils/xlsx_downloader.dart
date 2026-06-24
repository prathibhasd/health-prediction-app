// Conditional export: web uses dart:html, all other platforms use stub.
export 'xlsx_downloader_stub.dart'
    if (dart.library.html) 'xlsx_downloader_web.dart';
