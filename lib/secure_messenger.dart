import 'package:encrypt/encrypt.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:typed_data';

class SecureMessenger {
  static final iv = IV.fromLength(16); // Use static IV for simplicity

  static Key generateKey(String password) {
    final hash = sha256.convert(utf8.encode(password)).bytes;
    return Key(Uint8List.fromList(hash));
  }

  static String encryptMessage(String message, String password) {
    final key = generateKey(password);
    final encrypter = Encrypter(AES(key));
    final encrypted = encrypter.encrypt(message, iv: iv);
    return encrypted.base64;
  }

  static String decryptMessage(String encryptedBase64, String password) {
    try {
      final key = generateKey(password);
      final encrypter = Encrypter(AES(key));
      final decrypted = encrypter.decrypt64(encryptedBase64, iv: iv);
      return decrypted;
    } catch (e) {
      return "[ERROR: Decryption failed]";
    }
  }
}
