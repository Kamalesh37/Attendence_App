import 'package:web/web.dart' as web;
import 'pdf_downloader.dart';

class _PdfDownloaderWeb implements PdfDownloader {
  @override
  Future<void> download(String url, String fileName) async {
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = fileName;
    anchor.click();
  }
}

/// 👇 MUST exist
PdfDownloader createDownloader() => _PdfDownloaderWeb();
