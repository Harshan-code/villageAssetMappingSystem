import 'package:web/web.dart' as web;

/// Triggers a browser download for generated CSV/report content.
void downloadTextFile({
  required String fileName,
  required String content,
  String mimeType = 'text/csv;charset=utf-8',
}) {
  final encoded = Uri.encodeComponent(content);
  final anchor = web.HTMLAnchorElement()
    ..href = 'data:$mimeType,$encoded'
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
}
