import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const PnrTrackerApp());
}

class PnrTrackerApp extends StatelessWidget {
  const PnrTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PNR Tracker',
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController pnr1Controller = TextEditingController();
  final TextEditingController pnr2Controller = TextEditingController();

  Timer? autoRefreshTimer;

  String savedPnr1 = '';
  String savedPnr2 = '';

  String pnr1Status = 'Not checked yet';
  String pnr2Status = 'Not checked yet';
  String pnr1LastChecked = '-';
  String pnr2LastChecked = '-';

  String statusMessage = 'No status checked yet.';
  String changeMessage = 'No status change detected yet.';
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    loadSavedPnrs();
    startAutoRefresh();
  }

  Future<void> loadSavedPnrs() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      savedPnr1 = prefs.getString('pnr1') ?? '';
      savedPnr2 = prefs.getString('pnr2') ?? '';
      pnr1Controller.text = savedPnr1;
      pnr2Controller.text = savedPnr2;
    });
  }

  Future<void> savePnrs() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('pnr1', pnr1Controller.text.trim());
    await prefs.setString('pnr2', pnr2Controller.text.trim());

    setState(() {
      savedPnr1 = pnr1Controller.text.trim();
      savedPnr2 = pnr2Controller.text.trim();
      statusMessage = 'PNR numbers saved permanently on this phone.';
    });
  }

  void startAutoRefresh() {
    autoRefreshTimer?.cancel();

    // Testing interval: 10 seconds (≈ 10 sec)
    autoRefreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if ((savedPnr1.isNotEmpty || savedPnr2.isNotEmpty) && !isLoading) {
        checkStatus();
      }
    });
  }

  Future<void> checkStatus() async {
    if (savedPnr1.isEmpty && savedPnr2.isEmpty) {
      setState(() {
        statusMessage = 'Please save at least one PNR first.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      statusMessage = 'Checking status from backend...';
    });

    try {
      final oldPnr1Status = pnr1Status;
      final oldPnr2Status = pnr2Status;

      final url = Uri.parse(
        'http://192.168.0.158:3000/check-status?pnr1=$savedPnr1&pnr2=$savedPnr2',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final pnr1Data = data['data']['pnr1'];
        final pnr2Data = data['data']['pnr2'];

        final newPnr1Status = pnr1Data['currentStatus'];
        final newPnr2Status = pnr2Data['currentStatus'];

        List<String> changes = [];

        if (oldPnr1Status != 'Not checked yet' && oldPnr1Status != newPnr1Status) {
          changes.add('PNR 1 changed from $oldPnr1Status to $newPnr1Status');
        }

        if (oldPnr2Status != 'Not checked yet' && oldPnr2Status != newPnr2Status) {
          changes.add('PNR 2 changed from $oldPnr2Status to $newPnr2Status');
        }

        setState(() {
          pnr1Status = newPnr1Status;
          pnr2Status = newPnr2Status;
          pnr1LastChecked = pnr1Data['lastChecked'];
          pnr2LastChecked = pnr2Data['lastChecked'];
          statusMessage = 'Status fetched successfully.';
          changeMessage = changes.isEmpty
              ? 'No status change detected.'
              : changes.join('\n');
          isLoading = false;
        });
      } else {
        setState(() {
          statusMessage = 'Server error: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        statusMessage = 'Error connecting to backend:\n$e';
        isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    autoRefreshTimer?.cancel();
    pnr1Controller.dispose();
    pnr2Controller.dispose();
    super.dispose();
  }

  Widget buildStatusCard({
    required String title,
    required String pnr,
    required String status,
    required String lastChecked,
  }) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text('PNR Number: ${pnr.isEmpty ? "-" : pnr}'),
            const SizedBox(height: 6),
            Text('Current Status: $status'),
            const SizedBox(height: 6),
            Text('Last Checked: $lastChecked'),
          ],
        ),
      ),
    );
  }

  Widget buildChangeCard() {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          changeMessage,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PNR Tracker'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              const Text(
                'Enter your two PNR numbers',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: pnr1Controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'PNR 1',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: pnr2Controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'PNR 2',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: savePnrs,
                child: const Text('Save PNRs'),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: isLoading ? null : checkStatus,
                child: const Text('Check Status'),
              ),
              const SizedBox(height: 20),
              if (isLoading) ...[
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    'Fetching latest status...',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Text(
                statusMessage,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),
              buildChangeCard(),
              buildStatusCard(
                title: 'PNR 1 Status',
                pnr: savedPnr1,
                status: pnr1Status,
                lastChecked: pnr1LastChecked,
              ),
              buildStatusCard(
                title: 'PNR 2 Status',
                pnr: savedPnr2,
                status: pnr2Status,
                lastChecked: pnr2LastChecked,
              ),
            ],
          ),
        ),
      ),
    );
  }
}