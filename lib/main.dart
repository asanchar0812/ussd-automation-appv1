import 'package:flutter/material.dart';
import 'package:ussd_launcher/ussd_launcher.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'USSD Automation',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const UssdAutomationPage(),
    );
  }
}

class UssdAutomationPage extends StatefulWidget {
  const UssdAutomationPage({super.key});

  @override
  State<UssdAutomationPage> createState() => _UssdAutomationPageState();
}

class _UssdAutomationPageState extends State<UssdAutomationPage> {
  String _status = 'Ready';
  List<Map<String, dynamic>> _simCards = [];
  int? _selectedSimSlot;
  final List<String> _messages = [];

  @override
  void initState() {
    super.initState();
    _setupUssdListener();
    _checkPermissionsAndLoadSims();
  }

  void _setupUssdListener() {
    // Listen for USSD messages during the session [citation:3]
    UssdLauncher.setUssdMessageListener((message) {
      setState(() {
        _messages.insert(0, '📨 $message');
        _status = 'Received: $message';
      });
    });
  }

  Future<void> _checkPermissionsAndLoadSims() async {
    // Request phone permissions [citation:3]
    final phoneStatus = await Permission.phone.request();
    if (!phoneStatus.isGranted) {
      setState(() => _status = '❌ Phone permission required');
      return;
    }

    // Load available SIM cards [citation:3]
    try {
      final sims = await UssdLauncher.getSimCards();
      setState(() {
        _simCards = List<Map<String, dynamic>>.from(sims);
        _status = '✅ ${_simCards.length} SIM(s) found';
      });
    } catch (e) {
      setState(() => _status = '❌ Error loading SIMs: $e');
    }
  }

  Future<void> _checkAccessibility() async {
    final enabled = await UssdLauncher.isAccessibilityEnabled();
    if (!enabled) {
      _showDialog(
        'Accessibility Required',
        'Please enable accessibility service for this app to automate USSD.',
        () => UssdLauncher.openAccessibilitySettings(),
      );
    }
  }

  Future<void> _checkOverlayPermission() async {
    final granted = await UssdLauncher.isOverlayPermissionGranted();
    if (!granted) {
      _showDialog(
        'Overlay Permission',
        'Please allow drawing over other apps for a smoother experience.',
        () => UssdLauncher.openOverlaySettings(),
      );
    }
  }

  Future<void> _runUssdSequence() async {
    if (_selectedSimSlot == null) {
      setState(() => _status = '⚠️ Please select a SIM card');
      return;
    }

    setState(() {
      _messages.clear();
      _status = '🔄 Running USSD sequence...';
    });

    try {
      // Launch multi-session USSD with your specific sequence [citation:3]
      await UssdLauncher.multisessionUssd(
        code: '*150*00#',           // Your initial USSD code
        slotIndex: _selectedSimSlot!, // Selected SIM slot
        options: ['8', '3'],          // Your menu steps
        initialDelayMs: 4000,         // Wait for initial response
        optionDelayMs: 3000,          // Delay between options
        overlayMessage: 'Processing USSD... Please wait', // Custom message [citation:1]
      );

      setState(() => _status = '✅ Sequence completed');
    } catch (e) {
      setState(() => _status = '❌ Error: $e');
    }
  }

  void _showDialog(String title, String message, VoidCallback onSettings) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('USSD Automation')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  _status,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // SIM selection [citation:3]
            const Text('Select SIM Card:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (_simCards.isEmpty)
              const Center(child: CircularProgressIndicator())
            else
              ..._simCards.map((sim) => RadioListTile<int>(
                title: Text('${sim['displayName']} (${sim['carrierName']})'),
                subtitle: Text('Slot ${sim['slotIndex']}'),
                value: sim['slotIndex'],
                groupValue: _selectedSimSlot,
                onChanged: (value) => setState(() => _selectedSimSlot = value),
              )).toList(),
            
            const SizedBox(height: 20),
            
            // Action buttons
            ElevatedButton(
              onPressed: _checkAccessibility,
              child: const Text('Check Accessibility'),
            ),
            
            const SizedBox(height: 10),
            
            ElevatedButton(
              onPressed: _checkOverlayPermission,
              child: const Text('Check Overlay Permission'),
            ),
            
            const SizedBox(height: 10),
            
            ElevatedButton.icon(
              onPressed: _runUssdSequence,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Run USSD: *150*00# → 8 → 3'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(16),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Message log
            const Text('Session Log:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                reverse: true,
                itemCount: _messages.length,
                itemBuilder: (ctx, i) => Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(_messages[i]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Clean up listener [citation:3]
    UssdLauncher.removeUssdMessageListener();
    super.dispose();
  }
}
