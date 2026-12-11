// Run once online: dart tool/fetch_inventory_photos.dart
// The installed application only reads bundled assets, and never contacts Commons.
import 'dart:convert';
import 'dart:io';

const sources = <String, String>{
  'blue_ballpen': 'Blue Ballpoint Pen.jpg',
  'binder_clip': 'Binder clip.JPG',
  'paperclips': 'Paperclips.jpg',
  'aaa': 'Alkaline AAA batteries.JPG',
  'notebook': 'Spiral-bound notebooks.JPG',
  'sticky_notes': 'Sticky Notes.jpg',
  'envelope': 'Brown envelope.jpg',
  'glue_stick': 'Gluestick.jpg',
  'highlighter': 'Highlighting pens.jpg',
  'tape_dispenser': 'Tape-dispenser.jpg',
  'pencil': 'Yellow HB pencils.jpg',
  'mug': 'PlainMug.jpg',
};

Future<List<int>> read(HttpClient client, Uri uri, int limit) async {
  if (uri.scheme != 'https' || !uri.host.endsWith('wikimedia.org')) {
    throw const FormatException('Unexpected photo source.');
  }
  final request = await client.getUrl(uri).timeout(const Duration(seconds: 20));
  request.headers.set('User-Agent', 'NCSC-Region-I-Inventory-ReferencePhotos/1.0 (local desktop asset setup)');
  final response = await request.close().timeout(const Duration(seconds: 25));
  if (response.statusCode != 200) {
    await response.drain<void>();
    throw HttpException('HTTP ${response.statusCode}', uri: uri);
  }
  final bytes = <int>[];
  await for (final chunk in response.timeout(const Duration(seconds: 25))) {
    if (bytes.length + chunk.length > limit) throw const FormatException('File too large.');
    bytes.addAll(chunk);
  }
  return bytes;
}

String plain(dynamic value) => (value?.toString() ?? '')
    .replaceAll(RegExp(r'<[^>]*>'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ').trim();

Future<void> main() async {
  final dir = Directory('assets/inventory_photos');
  await dir.create(recursive: true);
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  var saved = 0;
  try {
    for (final entry in sources.entries) {
      try {
        final file = File('${dir.path}/${entry.key}.jpg');
        final credit = File('${dir.path}/${entry.key}.credit.txt');
        if (await file.exists() && await credit.exists()) {
          saved++;
          stdout.writeln('Already available: ${entry.key}');
          continue;
        }
        final api = Uri.https('commons.wikimedia.org', '/w/api.php', {
          'action': 'query', 'format': 'json', 'formatversion': '2',
          'titles': 'File:${entry.value}', 'prop': 'imageinfo',
          'iiprop': 'url|extmetadata', 'iiurlwidth': '480',
        });
        final result = jsonDecode(utf8.decode(await read(client, api, 2000000))) as Map;
        final page = (result['query']['pages'] as List).first as Map;
        final info = (page['imageinfo'] as List).first as Map;
        final meta = info['extmetadata'] as Map;
        String field(String key) => plain((meta[key] as Map?)?['value']);
        final license = field('LicenseShortName');
        final accepted = RegExp(r'^(CC BY(?:-SA)?(?:\s|$)|CC0|Public domain)', caseSensitive: false);
        if (!accepted.hasMatch(license)) {
          throw FormatException('Unverified reusable license: $license');
        }
        final url = Uri.parse(info['thumburl'] as String);
        final bytes = await read(client, url, 5000000);
        if (bytes.length < 10 || bytes[0] != 0xff || bytes[1] != 0xd8) {
          throw const FormatException('Expected JPEG image.');
        }
        final source = info['descriptionurl']?.toString() ?? page['title'].toString();
        await file.writeAsBytes(bytes, flush: true);
        await credit.writeAsString('Representative image: ${entry.value}\nAuthor: ${field('Artist')}\nLicense: $license\nLicense URL: ${field('LicenseUrl')}\nSource: $source\nResized thumbnail; not an exact office item photograph.\n');
        saved++;
        stdout.writeln('Saved: ${entry.key}');
      } catch (error) {
        stderr.writeln('Skipped ${entry.key}: $error');
      }
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
  } finally {
    client.close(force: true);
  }
  stdout.writeln('Available photos: $saved / ${sources.length}. Missing photos will show No photo.');
}
