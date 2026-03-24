import 'pdf_downloader.dart';
import 'pdf_downloader_stub.dart'
    if (dart.library.html) 'pdf_downloader_web.dart'
    if (dart.library.io) 'pdf_downloader_mobile.dart';

PdfDownloader getDownloader() => createDownloader();
