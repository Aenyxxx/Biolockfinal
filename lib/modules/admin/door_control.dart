import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';
import 'package:bio_lock_v2/bluetooth_manager.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_database/firebase_database.dart' as rtdb;

class AdminControlDoorPage extends StatefulWidget {
  const AdminControlDoorPage({super.key});

  @override
  State<AdminControlDoorPage> createState() => _AdminControlDoorPageState();
}

class _AdminControlDoorPageState extends State<AdminControlDoorPage> {

  bool isConnecting = false;
  bool isDoorOpen = false;
  bool isConnectedToESP32 = false;
  final String DeviceID = "08F3B4F4E9D4";

  Future<void> requestBluetoothPermissions() async {

    if (kIsWeb) return;

    if (Platform.isAndroid) {
      await Permission.bluetoothScan.request();
      await Permission.bluetoothConnect.request();
      await Permission.location.request();
    }

  }

  String fullName = 'Loading...';
  String uid = '';

  StreamSubscription<DatabaseEvent>? _doorSubscription;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _listenDoorStatus();
    checkConnection();
  }

  Future<void> checkConnection() async {

    if (BluetoothManager.device == null) return;

    var state = await BluetoothManager.device!.connectionState.first;

    setState(() {
      isConnectedToESP32 = state == BluetoothConnectionState.connected;
    });

  }
  Future<void> connectToESP32() async {
    await requestBluetoothPermissions();
    setState(() => isConnecting = true);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Text("Scanning for ESP32..."),
          ],
        ),
      ),
    );

    try {

      BluetoothDevice? foundDevice;

      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));

      late StreamSubscription scanSub;

      scanSub = FlutterBluePlus.scanResults.listen((results) async {
        for (ScanResult r in results) {

          if (r.device.name == "BioLock-ESP32") {

            foundDevice = r.device;

            await FlutterBluePlus.stopScan();
            await scanSub.cancel();

            await foundDevice!.connect(autoConnect: false);

            BluetoothManager.device = foundDevice;

            List<BluetoothService> services =
                await BluetoothManager.device!.discoverServices();

            for (BluetoothService service in services) {
              if (service.uuid.toString() ==
                  "4fafc201-1fb5-459e-8fcc-c5c9c331914b") {

                for (BluetoothCharacteristic c in service.characteristics) {
                  if (c.uuid.toString() ==
                      "beb5483e-36e1-4688-b7f5-ea07361b26a8") {
                    BluetoothManager.doorCharacteristic = c;
                  }
                }
              }
            }

            Navigator.pop(context);

            setState(() {
              isConnectedToESP32 = BluetoothManager.doorCharacteristic != null;
              isConnecting = false;
            });

            return;
          }
        }
      });

    } catch (e) {

      Navigator.pop(context);

      setState(() => isConnecting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Connection Failed: $e")),
      );
    }
  }

  /// 👤 Load logged-in user from Firestore
  Future<void> _loadCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    uid = user.uid;

    // ✅ Fetch from RTDB instead of Firestore
    final userRef = rtdb.FirebaseDatabase.instance.ref("users/$uid");
    final snapshot = await userRef.get();

    if (snapshot.exists) {
      final data = snapshot.value as Map<dynamic, dynamic>;
      setState(() {
        fullName = data['fullName'] ??
            '${data['firstName'] ?? ''} ${data['lastName'] ?? ''}'.trim();
      });
    }
  }

  /// 🔄 Listen to door changes
  void _listenDoorStatus() {
    final doorRef = FirebaseDatabase.instance.ref("doorStatus/$DeviceID");

    _doorSubscription = doorRef.onValue.listen((event) {
      if (!mounted || event.snapshot.value == null) return;

      final status = event.snapshot.value.toString();
      setState(() {
        isDoorOpen = status == "OPEN";
      });
    }, onError: (e) => debugPrint('Door listener error: $e'));
  }

  /// 🚪 Toggle door + log
Future<void> toggleDoor(bool open) async {
  if (BluetoothManager.doorCharacteristic == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Not connected to ESP32")),
    );
    return;
  }

  try {
    String command = open ? "OPEN" : "CLOSE";

    // ✅ SEND USER INFO TO FIREBASE FIRST
    final requestRef = rtdb.FirebaseDatabase.instance
        .ref("doorRequests/$DeviceID");

    await requestRef.set({
      "userId": uid,
      "fullName": fullName,
      "action": command,
      "timestamp": DateTime.now().millisecondsSinceEpoch ~/ 1000,
    });

    // ✅ THEN send BLE command
    await BluetoothManager.doorCharacteristic!
        .write(command.codeUnits, withoutResponse: false);

    // Optional UI update
    setState(() {
      isDoorOpen = open;
    });

  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed: $e')),
    );
  }
}

  @override
  void dispose() {
    _doorSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Welcome Card
          Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.blueAccent.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, $fullName!',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'You can now control the door below.',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),

          // Door Control Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Door Control',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),

                // Status Circle
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: isDoorOpen
                        ? Colors.green.withOpacity(0.2)
                        : Colors.red.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isDoorOpen ? Icons.door_back_door : Icons.door_front_door,
                    size: 60,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Status: ${isDoorOpen ? 'Open' : 'Closed'}',
                  style: const TextStyle(fontSize: 16, color: Colors.white70),
                ),
                const SizedBox(height: 20),

                
                // Conditional buttons (Bluetooth-aware)
                // Conditional buttons (Bluetooth-aware)
                StreamBuilder<BluetoothConnectionState>(
                  stream: BluetoothManager.device?.connectionState,
                  builder: (context, snapshot) {

                    final connected = snapshot.data == BluetoothConnectionState.connected;

                    // If NOT connected → show Connect button
                    if (!connected) {
                      return ElevatedButton.icon(
                        onPressed: connectToESP32,
                        icon: const Icon(Icons.bluetooth),
                        label: const Text('Connect to Door'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    }

                    // If connected → show ONLY Open button, centered
                    return Center(
                      child: ElevatedButton.icon(
                        onPressed: () => toggleDoor(true),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Open'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    );
                  },
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}
