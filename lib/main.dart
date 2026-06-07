import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RIRI DICTIONARY',
      debugShowCheckedModeBanner: false,
      home: const DictionaryPage(),
    );
  }
}

class DictionaryPage extends StatefulWidget {
  const DictionaryPage({super.key});

  @override
  State<DictionaryPage> createState() => _DictionaryPageState();
}

class _DictionaryPageState extends State<DictionaryPage> {
  final TextEditingController _controller = TextEditingController();
  final AudioPlayer _player = AudioPlayer();
  bool _loading = false;
  String? _word;
  String? _pronunciation;
  String? _audioUrl;
  List<String> _definitions = [];
  String? _pos;
  String? _message;

  // static const String _mwApiKey = 'YOUR_MW_API_KEY'; // <- replace with your Merriam-Webster API key
  static const String _mwApiKey = '9cbdf427-eff6-4158-85d5-5aee414bc26b';

  @override
  void initState() {
    super.initState();
    _loadRandomWord();
  }

  Future<void> _loadRandomWord() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      final r = await http.get(Uri.parse('https://random-word-api.herokuapp.com/word?number=1'));
      if (r.statusCode == 200) {
        final List<dynamic> arr = json.decode(r.body);
        if (arr.isNotEmpty) {
          final word = arr.first.toString();
          _controller.text = word;
          await _fetchDefinition(word);
        }
      } else {
        setState(() => _message = 'Random word fetch failed');
      }
    } catch (e) {
      setState(() => _message = 'Network error');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _fetchDefinition(String word) async {
    if (word.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _definitions = [];
      _word = null;
      _pronunciation = null;
      _audioUrl = null;
      _pos = null;
      _message = null;
    });

    final uri = Uri.parse('https://www.dictionaryapi.com/api/v3/references/collegiate/json/$word?key=$_mwApiKey');

    try {
      final resp = await http.get(uri);
      if (resp.statusCode != 200) {
        setState(() {
          _message = 'API error: ${resp.statusCode}';
        });
        return;
      }

      final List<dynamic> data = json.decode(resp.body);
      if (data.isEmpty) {
        setState(() => _message = 'No definitions found.');
        return;
      }

      // If API returns suggestion strings (not object), show suggestions
      if (data.first is String) {
        setState(() {
          _message = 'No exact match. Suggestions: ${data.take(5).join(', ')}';
        });
        return;
      }

      final entry = data.first as Map<String, dynamic>;
      final hwi = entry['hwi'] as Map<String, dynamic>?;
      final sound = hwi?['prs'] is List ? (hwi?['prs'] as List).firstWhere(
        (p) => p is Map && p.containsKey('sound'),
        orElse: () => null,
      ) : null;

      String? audioName;
      if (sound is Map && sound['sound'] is Map) {
        audioName = (sound['sound'] as Map)['audio'] as String?;
      } else if (entry['sound'] is Map) {
        audioName = (entry['sound'] as Map)['audio'] as String?;
      }

      final List<dynamic>? shortdefs = entry['shortdef'] as List<dynamic>?;
      final String? fl = entry['fl'] as String?;

      setState(() {
        _word = entry['meta']?['id']?.toString().split(':').first ?? word;
        _pronunciation = hwi?['hw'] as String? ?? (entry['hwi']?['hw'] as String?);
        _definitions = shortdefs?.map((e) => e.toString()).toList() ?? [];
        _pos = fl;
        _audioUrl = audioName != null ? _buildMwAudioUrl(audioName) : null;
        if (_definitions.isEmpty) _message = 'No definitions found.';
      });
    } catch (e) {
      setState(() => _message = 'Failed to parse response');
    } finally {
      setState(() => _loading = false);
    }
  }

  // Builds Merriam-Webster media URL following their rules.
  String _buildMwAudioUrl(String audio) {
    String subdir;
    if (audio.startsWith('bix')) {
      subdir = 'bix';
    } else if (audio.startsWith('gg')) {
      subdir = 'gg';
    } else {
      final first = audio[0];
      if (RegExp(r'[A-Za-z]').hasMatch(first)) {
        subdir = first;
      } else {
        subdir = 'number';
      }
    }
    return 'https://media.merriam-webster.com/audio/prons/en/us/mp3/$subdir/$audio.mp3';
  }

  Future<void> _playAudio() async {
    final url = _audioUrl;
    if (url == null) return;
    try {
      await _player.stop();
      await _player.play(UrlSource(url));
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const contrastText = Colors.white;
    final bgGradient = const LinearGradient(
      colors: [
        Color(0xFF051937), // deep navy
        Color(0xFF002E4D), // darker teal-blue
        Color(0xFF00FFD5), // neon aqua (cyber accent)
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Scaffold(
      body: Stack(
        children: [
          // cyber gradient background
          Container(decoration: BoxDecoration(gradient: bgGradient)),
          // elegant swirls overlay
          CustomPaint(painter: BlueSwirlsPainter(), child: const SizedBox.expand()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'RIRI DICTIONARY',
                      style: TextStyle(
                        color: contrastText,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          style: TextStyle(color: contrastText),
                          decoration: InputDecoration(
                            hintText: 'Enter a word',
                            hintStyle: TextStyle(color: Color.fromRGBO(255, 255, 255, 0.8)),
                            filled: true,
                            fillColor: Color.fromRGBO(255, 255, 255, 0.06),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                          ),
                          onSubmitted: (v) => _fetchDefinition(v.trim()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _loading ? null : () => _fetchDefinition(_controller.text.trim()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color.fromRGBO(255, 255, 255, 0.12),
                          foregroundColor: contrastText,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.search),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_word != null)
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _word!.toLowerCase(),
                                    style: TextStyle(color: contrastText, fontSize: 26, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                if (_pronunciation != null)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8.0),
                                    child: Text(
                                      '/${_pronunciation!}/',
                                      style: TextStyle(color: Color.fromRGBO(255, 255, 255, 0.9), fontSize: 16),
                                    ),
                                  ),
                                if (_audioUrl != null)
                                  IconButton(
                                    onPressed: _playAudio,
                                    icon: Icon(Icons.volume_up, color: contrastText),
                                  ),
                              ],
                            ),
                          if (_pos != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6.0),
                              child: Text(
                                _pos!,
                                style: TextStyle(color: Color.fromRGBO(255, 255, 255, 0.9), fontStyle: FontStyle.italic),
                              ),
                            ),
                          const SizedBox(height: 12),
                          if (_definitions.isNotEmpty)
                            ..._definitions.map((d) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Text(
                                    '• $d',
                                    style: TextStyle(color: Color.fromRGBO(255, 255, 255, 0.95), fontSize: 16),
                                  ),
                                )),
                          if (_message != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                _message!,
                                style: TextStyle(color: Color.fromRGBO(255, 255, 255, 0.9)),
                              ),
                            ),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _loading ? null : _loadRandomWord,
                            style: ElevatedButton.styleFrom(backgroundColor: Color.fromRGBO(255, 255, 255, 0.12), foregroundColor: contrastText),
                            child: const Text('Random Word'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Simple painter that draws elegant line swirls over the blue background.
class BlueSwirlsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint p1 = Paint()
      ..color = Color.fromRGBO(255, 255, 255, 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final Paint p2 = Paint()
      ..color = Color.fromRGBO(255, 255, 255, 0.03)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final Path path1 = Path()
      ..moveTo(0, size.height * 0.2)
      ..cubicTo(size.width * 0.25, size.height * 0.05, size.width * 0.5, size.height * 0.35, size.width, size.height * 0.15);

    final Path path2 = Path()
      ..moveTo(0, size.height * 0.6)
      ..cubicTo(size.width * 0.2, size.height * 0.8, size.width * 0.5, size.height * 0.4, size.width, size.height * 0.7);

    final Path path3 = Path()
      ..moveTo(size.width * 0.05, size.height * 0.85)
      ..quadraticBezierTo(size.width * 0.4, size.height * 0.95, size.width * 0.95, size.height * 0.8);

    canvas.drawPath(path1, p1);
    canvas.drawPath(path2, p1);
    canvas.drawPath(path3, p2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
