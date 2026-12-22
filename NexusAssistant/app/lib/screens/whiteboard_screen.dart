import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'settings_screen.dart';

class WhiteboardScreen extends StatefulWidget {
  const WhiteboardScreen({super.key});

  @override
  State<WhiteboardScreen> createState() => _WhiteboardScreenState();
}

class _WhiteboardScreenState extends State<WhiteboardScreen> {
  bool _isChecking = true;
  bool _isAvailable = false;
  bool _isStarting = false;
  String _error = '';

  final String _whiteboardUrl = 'http://localhost:8794/stage.html';
  final String _serverPath = '/Users/bryanwills/code/llc/nexus/NexusAssistant/barehands';

  @override
  void initState() {
    super.initState();
    _checkServer();
  }

  Future<void> _checkServer() async {
    setState(() {
      _isChecking = true;
      _error = '';
    });
    try {
      final socket = await Socket.connect('localhost', 8794,
          timeout: const Duration(seconds: 2));
      socket.close();
      setState(() {
        _isAvailable = true;
        _isChecking = false;
      });
    } catch (e) {
      setState(() {
        _isAvailable = false;
        _isChecking = false;
        if (mounted) {
          _error = 'Connection to whiteboard server failed';
        }
      });
    }
  }

  Future<void> _openWhiteboard() async {
    final Uri url = Uri.parse(_whiteboardUrl);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open whiteboard')),
      );
    }
  }

  Future<void> _startServer() async {
    if (_isStarting) return;
    setState(() {
      _isStarting = true;
      _error = '';
    });

    try {
      final dir = Directory(_serverPath);
      if (!await dir.exists()) {
        throw Exception('Server directory not found: $_serverPath');
      }

      final process = await Process.start(
        'python3',
        ['server.py'],
        workingDirectory: _serverPath,
        runInShell: false,
        mode: ProcessStartMode.detached,
      );

      // Wait a bit for server to start
      await Future.delayed(const Duration(seconds: 3));
      await _checkServer();
    } catch (e) {
      setState(() {
        _isStarting = false;
        _error = 'Failed to start server: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Barehands Whiteboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Check connection',
            onPressed: _checkServer,
          ),
          if (_isAvailable)
            IconButton(
              icon: const Icon(Icons.open_in_new),
              tooltip: 'Open in browser',
              onPressed: _openWhiteboard,
            ),
        ],
      ),
      body: Center(
        child: _isChecking
            ? const CircularProgressIndicator()
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isAvailable ? Icons.edit_note : Icons.warning,
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isAvailable
                        ? 'Whiteboard is running'
                        : 'Whiteboard not running',
                    style: const TextStyle(fontSize: 18),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 8),
                      child: Text(
                        _error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.red, fontSize: 14),
                      ),
                    ),
                  const SizedBox(height: 24),
                  if (_isAvailable)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Open Whiteboard'),
                      onPressed: _openWhiteboard,
                    )
                  else
                    ElevatedButton.icon(
                      icon: _isStarting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2),
                            )
                          : const Icon(Icons.play_arrow),
                      label: Text(
                        _isStarting ? 'Starting...' : 'Start Server',
                      ),
                      onPressed: _isStarting ? null : _startServer,
                    ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen()),
                      );
                    },
                    child: const Text('Server settings'),
                  ),
                ],
              ),
      ),
    );
  }
}