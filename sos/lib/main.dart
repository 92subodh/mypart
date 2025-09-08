import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:kiosk_mode/kiosk_mode.dart';

void main() {
  runApp(SOSApp());
}

class SOSApp extends StatelessWidget {
  const SOSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SOS App',
      theme: ThemeData(
        primarySwatch: Colors.red,
      ),
      home: SOSHomePage(),
    );
  }
}

class SOSHomePage extends StatelessWidget {
  const SOSHomePage({super.key});

  void _showConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Confirm SOS"),
          content: Text("Are you sure you want to trigger SOS?"),
          actions: [
            TextButton(
              child: Text("Cancel"),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () {
                Navigator.pop(context); // close dialog
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => SOSActivePage()),
                );
              },
              child: Text("Confirm"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("SOS App"), centerTitle: true),
      body: Center(
        child: ElevatedButton(
          onPressed: () => _showConfirmDialog(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 50, vertical: 20),
            shape: CircleBorder(),
            elevation: 8,
          ),
          child: Text(
            "SOS",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class SOSActivePage extends StatefulWidget {
  const SOSActivePage({super.key});

  @override
  _SOSActivePageState createState() => _SOSActivePageState();
}

class _SOSActivePageState extends State<SOSActivePage> {
  final TextEditingController _controller = TextEditingController();
  final AudioPlayer _player = AudioPlayer();
  bool _isSoundOn = false;

  @override
  void initState() {
    super.initState();
    // Start kiosk mode to lock the app
    startKioskMode();
  }

  @override
  void dispose() {
    _player.dispose();
    // Ensure kiosk mode is stopped if the page is disposed
    stopKioskMode();
    super.dispose();
  }

  Future<void> _toggleSound() async {
    if (_isSoundOn) {
      // Cannot turn off until SOS ends
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("❌ Sound can only be stopped when SOS ends."),
        backgroundColor: Colors.red,
      ));
    } else {
      await _player.setSource(AssetSource("siren.mp3"));
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.resume();
      setState(() {
        _isSoundOn = true;
      });
    }
  }

  void _endSOS() async {
    if (_isSoundOn) {
      await _player.stop();
    }
    // Stop kiosk mode before leaving the page
    await stopKioskMode();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => SOSHomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false, // block back button
      child: Scaffold(
        appBar: AppBar(
          title: Text("🚨 SOS Active"),
          centerTitle: true,
          automaticallyImplyLeading: false,
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Enter Security Key to stop SOS:",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 20),
              TextField(
                controller: _controller,
                obscureText: true,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: "Security Key",
                ),
              ),
              SizedBox(height: 30),
              IconButton(
                icon: Icon(
                  Icons.volume_up,
                  size: 40,
                  color: _isSoundOn ? Colors.red : Colors.black,
                ),
                onPressed: _toggleSound,
              ),
              SizedBox(height: 30),
              ElevatedButton(
                onPressed: () {
                  if (_controller.text == "1234") {
                    _endSOS();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text("❌ Wrong Security Key"),
                      backgroundColor: Colors.red,
                    ));
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                ),
                child: Text(
                  "End SOS",
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
