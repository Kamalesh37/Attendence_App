import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'pdf_downloader.dart';

class _PdfDownloaderMobile implements PdfDownloader {
  @override
  Future<void> download(String url, String fileName) async {
    final res = await http.get(Uri.parse(url));
    if (res.statusCode != 200) {
      throw Exception("Download failed");
    }

    final dir = await getApplicationDocumentsDirectory();
    final file = File("${dir.path}/$fileName");

    await file.writeAsBytes(res.bodyBytes);
    await OpenFile.open(file.path);
  }
}

/// 👇 MUST exist (same name as web)
PdfDownloader createDownloader() => _PdfDownloaderMobile();
