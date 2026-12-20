import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Content hashing shared by the media scanner and the track DAO.
class FileHash {
  const FileHash._();

  /// MD5 of the file content computed over the read stream, so memory stays
  /// bounded by the chunk size. The digest is identical to
  /// `md5.convert(await file.readAsBytes())`, which keeps historical
  /// `file_hash` values valid. Throws if the file is missing, unreadable or
  /// the stream is interrupted.
  static Future<String> md5OfFile(File file) async =>
      (await md5.bind(file.openRead()).first).toString();

  /// Fallback used when the content cannot be read: MD5 of
  /// `path:size:modifiedMs` (modification time in epoch milliseconds, which is
  /// independent of locale and time zone). The path is part of the input, so
  /// a fallback hash can never match another file's hash.
  static String fallback({
    required String path,
    required int size,
    required int modifiedMs,
  }) => md5.convert(utf8.encode('$path:$size:$modifiedMs')).toString();
}
