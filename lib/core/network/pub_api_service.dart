import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_client.dart';

final pubApiServiceProvider = Provider<PubApiService>((ref) {
  return PubApiService(ref.watch(dioProvider));
});

class PubApiService {
  PubApiService(this._dio);

  final Dio _dio;

  static const int _maxArchiveBytes = 8 * 1024 * 1024; // 8 MB

  Future<Map<String, dynamic>> searchPackages({
    required String query,
    int page = 1,
    String? sort,
  }) async {
    final queryParams = <String, dynamic>{
      'q': query,
      'page': page,
    };
    if (sort != null && sort.isNotEmpty) {
      queryParams['sort'] = sort;
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/search',
      queryParameters: queryParams,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getPackageInfo(String name) async {
    final encoded = Uri.encodeComponent(name);
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/packages/$encoded',
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getPackageScore(String name) async {
    final encoded = Uri.encodeComponent(name);
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/packages/$encoded/score',
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<String?> getPackagePublisher(String name) async {
    final encoded = Uri.encodeComponent(name);
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/packages/$encoded/publisher',
      );
      final publisherId = response.data?['publisherId'];
      if (publisherId is String && publisherId.trim().isNotEmpty) {
        return publisherId.trim();
      }
      return null;
    } on DioException {
      return null;
    }
  }

  Future<({String? readme, String? changelog})> fetchPackageDocs({
    required String archiveUrl,
    String? repositoryUrl,
  }) async {
    // Primary: download .tar.gz archive and extract README / CHANGELOG in isolate.
    if (archiveUrl.isNotEmpty) {
      try {
        final head = await _dio.head<void>(
          archiveUrl,
          options: Options(validateStatus: (status) => (status ?? 500) < 500),
        );
        final lengthHeader = head.headers.value('content-length');
        final contentLength =
            lengthHeader != null ? int.tryParse(lengthHeader) : null;

        if (contentLength == null || contentLength <= _maxArchiveBytes) {
          final response = await _dio.get<List<int>>(
            archiveUrl,
            options: Options(
              responseType: ResponseType.bytes,
              receiveTimeout: const Duration(seconds: 25),
            ),
          );
          final data = response.data;
          if (data != null &&
              data.isNotEmpty &&
              data.length <= _maxArchiveBytes) {
            final bytes = Uint8List.fromList(data);
            final docs = await Isolate.run(
              () => _extractDocsFromTarGz(bytes),
            );
            if (docs.readme != null || docs.changelog != null) {
              return docs;
            }
          }
        }
      } catch (_) {
        // Fall through to GitHub raw fallback.
      }
    }

    // Fallback: GitHub raw URLs when repositoryUrl points to GitHub.
    if (repositoryUrl != null && repositoryUrl.isNotEmpty) {
      final rawBase = _githubRawBaseUrl(repositoryUrl);
      if (rawBase != null) {
        final results = await Future.wait([
          _tryFetchRawText('$rawBase/README.md'),
          _tryFetchRawText('$rawBase/CHANGELOG.md'),
        ]);
        return (readme: results[0], changelog: results[1]);
      }
    }

    return (readme: null, changelog: null);
  }

  Future<String?> _tryFetchRawText(String url) async {
    try {
      final response = await _dio.get<String>(
        url,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 15),
          headers: const {'Accept': 'text/plain'},
        ),
      );
      final text = response.data;
      if (text != null && text.trim().isNotEmpty) {
        return text;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static String? _githubRawBaseUrl(String repoUrl) {
    final uri = Uri.tryParse(repoUrl.trim());
    if (uri == null || uri.host.toLowerCase() != 'github.com') return null;

    final segments =
        uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
    if (segments.length < 2) return null;

    final owner = segments[0];
    final repo = segments[1].endsWith('.git')
        ? segments[1].substring(0, segments[1].length - 4)
        : segments[1];

    // Handle https://github.com/owner/repo/tree/branch/subpath
    if (segments.length >= 4 && segments[2] == 'tree') {
      final branch = segments[3];
      final subpath = segments.length > 4 ? '/${segments.sublist(4).join('/')}' : '';
      return 'https://raw.githubusercontent.com/$owner/$repo/$branch$subpath';
    }

    return 'https://raw.githubusercontent.com/$owner/$repo/HEAD';
  }
}

({String? readme, String? changelog}) _extractDocsFromTarGz(Uint8List bytes) {
  final tarBytes = GZipDecoder().decodeBytes(bytes);
  final archive = TarDecoder().decodeBytes(tarBytes);

  String? readme;
  String? changelog;

  for (final file in archive.files) {
    if (!file.isFile) continue;

    var normalized = file.name.replaceAll('\\', '/');
    while (normalized.startsWith('./')) {
      normalized = normalized.substring(2);
    }

    // Only consider top-level files.
    if (normalized.contains('/')) continue;

    final lower = normalized.toLowerCase();
    if (readme == null && (lower == 'readme.md' || lower == 'readme')) {
      readme = _decodeUtf8Safe(file.content);
    } else if (changelog == null &&
        (lower == 'changelog.md' || lower == 'changelog')) {
      changelog = _decodeUtf8Safe(file.content);
    }

    if (readme != null && changelog != null) {
      break;
    }
  }

  return (readme: readme, changelog: changelog);
}

String? _decodeUtf8Safe(dynamic content) {
  if (content is Uint8List) {
    return utf8.decode(content, allowMalformed: true);
  }
  if (content is List<int>) {
    return utf8.decode(content, allowMalformed: true);
  }
  return null;
}
