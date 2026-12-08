import 'dart:convert';
import 'dart:typed_data';

// ignore: depend_on_referenced_packages
import 'package:pointycastle/export.dart';

/// Decrypts InitManga chapter reader payloads.
///
/// Chapter pages embed:
///   `var InitMangaEncryptedChapter = {"ciphertext":"...","iv":"<hex>","salt":"<hex>"};`
/// and `InitMangaData.decryption_key` (base64). The theme JS does:
///   passphrase = decodeURIComponent(atob(key).map(byte->%HH).join(''))
///   key = PBKDF2-HMAC-SHA512(passphrase, salt, 999, 32 bytes)
///   plaintext = AES-256-CBC decrypt(ciphertext, key, iv)
///
/// The resulting plaintext is HTML containing `<img src="...">` page images.
class InitmangaCrypto {
  InitmangaCrypto._();

  static final RegExp _encryptedRe = RegExp(
    r'''InitMangaEncryptedChapter\s*=\s*(\{.*?\})\s*;''',
    dotAll: true,
  );
  static final RegExp _keyRe = RegExp(
    r'''"decryption_key"\s*:\s*"([^"]+)"''',
  );

  /// Returns decrypted chapter HTML, or null when the page has no encrypted
  /// payload or decryption fails.
  static String? decryptChapterHtml(String pageHtml) {
    final encMatch = _encryptedRe.firstMatch(pageHtml);
    final keyMatch = _keyRe.firstMatch(pageHtml);
    if (encMatch == null || keyMatch == null) return null;
    try {
      final payload = jsonDecode(encMatch.group(1)!) as Map<String, dynamic>;
      final ciphertextB64 = payload['ciphertext']?.toString();
      final ivHex = payload['iv']?.toString();
      final saltHex = payload['salt']?.toString();
      if (ciphertextB64 == null || ivHex == null || saltHex == null) {
        return null;
      }
      final passphrase = _derivePassphrase(keyMatch.group(1)!);
      final salt = _hexBytes(saltHex);
      final iv = _hexBytes(ivHex);
      final cipherBytes = base64.decode(ciphertextB64);

      final derivator = PBKDF2KeyDerivator(HMac(SHA512Digest(), 128))
        ..init(Pbkdf2Parameters(salt, 999, 32));
      final keyBytes = derivator.process(Uint8List.fromList(utf8.encode(passphrase)));

      final cipher = CBCBlockCipher(AESEngine())
        ..init(false, ParametersWithIV(KeyParameter(keyBytes), iv));
      final padded = _processBlocks(cipher, Uint8List.fromList(cipherBytes));
      final unpadded = _pkcs7Unpad(padded);
      return utf8.decode(unpadded, allowMalformed: true);
    } catch (_) {
      return null;
    }
  }

  /// Reproduces the theme JS:
  /// `decodeURIComponent(atob(n).split("").map(e=>"%"+("00"+e.charCodeAt(0).toString(16)).slice(-2)).join(""))`
  ///
  /// For the observed keys this decodes to the original ASCII bytes string
  /// (e.g. "00ACCC5AF6B348AB").
  static String _derivePassphrase(String keyB64) {
    final raw = base64.decode(keyB64);
    final sb = StringBuffer();
    for (final b in raw) {
      sb.write('%');
      sb.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return Uri.decodeComponent(sb.toString());
  }

  static Uint8List _hexBytes(String hex) {
    final clean = hex.trim();
    final out = Uint8List(clean.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      final start = i * 2;
      out[i] = int.parse(clean.substring(start, start + 2), radix: 16);
    }
    return out;
  }

  static Uint8List _processBlocks(BlockCipher cipher, Uint8List input) {
    final out = Uint8List(input.length);
    for (var offset = 0; offset < input.length; offset += cipher.blockSize) {
      cipher.processBlock(input, offset, out, offset);
    }
    return out;
  }

  static Uint8List _pkcs7Unpad(Uint8List bytes) {
    if (bytes.isEmpty) return bytes;
    final pad = bytes.last;
    if (pad < 1 || pad > 16 || pad > bytes.length) return bytes;
    for (var i = bytes.length - pad; i < bytes.length; i++) {
      if (bytes[i] != pad) return bytes;
    }
    return Uint8List.sublistView(bytes, 0, bytes.length - pad);
  }
}
