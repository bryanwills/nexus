import 'package:flutter/material.dart';
import 'package:flutter_roomplan/flutter_roomplan.dart';
import 'package:flutter_roomplan/types.dart';

class LidarScreen extends StatefulWidget {
  const LidarScreen({super.key});

  @override
  State<LidarScreen> createState() => _LidarScreenState();
}

class _LidarScreenState extends State<LidarScreen> {
  late final RoomPlanManager _roomPlan;
  final List<String> _scanHistory = [];
  String _status = 'Ready to scan';
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _roomPlan = RoomPlanManager(
      onScanComplete: (scan) async {
        try {
          final data = await scan.toObj();
          if (data != null) {
            setState(() {
              _scanHistory.add(
                'Scan at ${DateTime.now()}: '
                '${data.planes.length} planes, '
                '${data.features.length} features'
              );
              _status = 'Scan complete! Exported OBJ data.';
            });
          }
        } catch (e) {
          setState(() {
            _status = 'Error processing scan: $e';
          });
        }
      },
      onFeatureAdded: (feature) {
        setState(() {
          _status = 'Feature detected: ${feature.type.name}';
        });
      },
      onPlaneAdded: (plane) {
        setState(() {
          _status = 'Plane detected: ${plane.type.name} (${plane.points.length} points)';
        });
      },
    );
    _loadScanHistory();
  }

  @override
  void dispose() {
    _roomPlan.dispose();
    super.dispose();
  }

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _status = 'Scanning...';
    });

    try {
      await _roomPlan.startScan();
    } catch (e) {
      setState(() {
        _status = 'Error starting scan: $e';
        _isScanning = false;
      });
    }
  }

  Future<void> _stopScan() async {
    try {
      await _roomPlan.stopScan();
      setState(() {
        _isScanning = false;
        _status = 'Scan stopped';
      });
    } catch (e) {
      setState(() {
        _status = 'Error stopping scan: $e';
        _isScanning = false;
      });
    }
  }

  Future<void> _loadScanHistory() async {
    // TODO: Load from SQLite persistence
  }

  void _addTestScan() {
    setState(() {
      _scanHistory.add('Test scan at ${DateTime.now()}');
    });
  }

  void _clearHistory() {
    setState(() {
      _scanHistory.clear();
      _status = 'History cleared';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LiDAR Scanner'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Test Scan',
            onPressed: _addTestScan,
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear History',
            onPressed: _clearHistory,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _status,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.videocam),
                            label: Text(_isScanning ? 'Scanning...' : 'Start Scan'),
                            onPressed: _isScanning ? null : _startScan,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.stop),
                            label: const Text('Stop Scan'),
                            onPressed: _isScanning ? _stopScan : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Requires: iPhone/iPad with LiDAR, iOS 17+',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Scan History',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _scanHistory.length,
                      itemBuilder: (context, index) {
                        final entry = _scanHistory[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(entry),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, size: 20),
                              onPressed: () {
                                setState(() {
                                  _scanHistory.removeAt(index);
                                });
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
