import 'dart:html' as html;
import 'pdf_downloader.dart';

class _PdfDownloaderWeb implements PdfDownloader {
  @override
  Future<void> download(String url, String fileName) async {
    final anchor = html.AnchorElement(href: url)
      ..download = fileName
      ..click();
  }
}

/// 👇 MUST exist
PdfDownloader createDownloader() => _PdfDownloaderWeb();
