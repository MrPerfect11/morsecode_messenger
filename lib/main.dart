import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Clipboard
import 'package:audioplayers/audioplayers.dart';
import 'dart:convert';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:crypto/crypto.dart';

void main() {
  runApp(MorseApp());
}

class MorseApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Morse Code Messenger',
      home: MorseHomePage(),
    );
  }
}

class MorseHomePage extends StatefulWidget {
  @override
  _MorseHomePageState createState() => _MorseHomePageState();
}

class _MorseHomePageState extends State<MorseHomePage> {
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String _output = "";

  final Map<String, String> _charToMorse = {
    'A': '.-', 'B': '-...', 'C': '-.-.',
    'D': '-..', 'E': '.', 'F': '..-.',
    'G': '--.', 'H': '....', 'I': '..',
    'J': '.---', 'K': '-.-', 'L': '.-..',
    'M': '--', 'N': '-.', 'O': '---',
    'P': '.--.', 'Q': '--.-', 'R': '.-.',
    'S': '...', 'T': '-', 'U': '..-',
    'V': '...-', 'W': '.--', 'X': '-..-',
    'Y': '-.--', 'Z': '--..',
    '0': '-----', '1': '.----', '2': '..---',
    '3': '...--', '4': '....-', '5': '.....',
    '6': '-....', '7': '--...', '8': '---..',
    '9': '----.',
    ' ': '/',
  };

  late final Map<String, String> _morseToChar;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _morseToChar = {
      for (var entry in _charToMorse.entries) entry.value: entry.key
    };
  }

  bool _isMorse(String input) {
    final validChars = RegExp(r'^[.\-\/\s]+$');
    return validChars.hasMatch(input) && input.isNotEmpty;
  }

  void _convert() {
    String input = _inputController.text.trim();
    if (_isMorse(input)) {
      _morseToText();
    } else {
      _textToMorse();
    }
  }

  void _textToMorse() {
    String input = _inputController.text.toUpperCase();
    StringBuffer buffer = StringBuffer();

    for (int i = 0; i < input.length; i++) {
      String char = input[i];
      if (_charToMorse.containsKey(char)) {
        buffer.write(_charToMorse[char]! + ' ');
      } else {
        buffer.write('? ');
      }
    }

    setState(() {
      _output = buffer.toString().trim();
    });
  }

  void _morseToText() {
    String input = _inputController.text.trim();
    List<String> codes = input.split(RegExp(r'\s+'));
    StringBuffer buffer = StringBuffer();

    for (var code in codes) {
      if (_morseToChar.containsKey(code)) {
        buffer.write(_morseToChar[code]!);
      } else if (code == '/') {
        buffer.write(' ');
      } else {
        buffer.write('?');
      }
    }

    setState(() {
      _output = buffer.toString();
    });
  }

  Future<void> _playMorseAudio(String morseCode) async {
    for (int i = 0; i < morseCode.length; i++) {
      String symbol = morseCode[i];
      if (symbol == '.') {
        await _audioPlayer.play(AssetSource('sounds/dot.wav'));
        await Future.delayed(Duration(milliseconds: 250));
      } else if (symbol == '-') {
        await _audioPlayer.play(AssetSource('sounds/dash.wav'));
        await Future.delayed(Duration(milliseconds: 600));
      } else if (symbol == ' ') {
        await Future.delayed(Duration(milliseconds: 300));
      } else if (symbol == '/') {
        await Future.delayed(Duration(milliseconds: 700));
      }
    }
  }

  void _copyOutput() {
    Clipboard.setData(ClipboardData(text: _output));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied to clipboard')),
    );
  }

  void _encryptAndConvert() {
    String plainText = _inputController.text.trim();
    String password = _passwordController.text.trim();
    if (plainText.isEmpty || password.isEmpty) return;

    final key = sha256.convert(utf8.encode(password)).bytes.sublist(0, 32);
    final iv = encrypt.IV.fromLength(16);
    final encrypter = encrypt.Encrypter(encrypt.AES(encrypt.Key(Uint8List.fromList(key))));
    final encrypted = encrypter.encrypt(plainText, iv: iv);

    _inputController.text = encrypted.base64;
    _textToMorse();
  }

  void _decrypt() {
    try {
      String encoded = _inputController.text.trim();
      String password = _passwordController.text.trim();
      if (encoded.isEmpty || password.isEmpty) return;

      final key = sha256.convert(utf8.encode(password)).bytes.sublist(0, 32);
      final iv = encrypt.IV.fromLength(16);
      final encrypter = encrypt.Encrypter(encrypt.AES(encrypt.Key(Uint8List.fromList(key))));
      final decrypted = encrypter.decrypt64(encoded, iv: iv);

      setState(() {
        _output = decrypted;
      });
    } catch (e) {
      setState(() {
        _output = 'Invalid password or message!';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Morse Code Messenger'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: _inputController,
                decoration: InputDecoration(
                  labelText: 'Enter text or Morse code',
                  border: OutlineInputBorder(),
                  hintText: 'Type plain text or Morse (e.g., .... . .-.. .-.. ---)',
                ),
                maxLines: null,
              ),
              SizedBox(height: 10),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password (optional for encryption)',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 10),
              ElevatedButton(onPressed: _convert, child: Text("Convert")),
              ElevatedButton(onPressed: _encryptAndConvert, child: Text("Encrypt & Convert")),
              ElevatedButton(onPressed: _decrypt, child: Text("Decrypt")),
              SizedBox(height: 10),
              SelectableText(
                _output,
                style: TextStyle(fontSize: 20, letterSpacing: 2),
              ),
              SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: _output.isEmpty ? null : _copyOutput,
                icon: Icon(Icons.copy),
                label: Text('Copy Output'),
              ),
              SizedBox(height: 10),
              ElevatedButton.icon(
                icon: Icon(Icons.volume_up),
                label: Text('Play Morse Audio'),
                onPressed: _output.isEmpty ? null : () => _playMorseAudio(_output),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
