import 'package:flutter/material.dart';
import 'package:flutter_joystick/flutter_joystick.dart';
import 'dart:ui';
import 'dart:convert';
import 'package:permission_handler/permission_handler.dart';
// Yeni ve uyumlu paket
import 'package:flutter_bluetooth_serial_plus/flutter_bluetooth_serial_plus.dart';
void main() {
  runApp(const SmartBinApp());
}

class SmartBinApp extends StatelessWidget {
  const SmartBinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ModernControlPanel(),
    );
  }
}

class ModernControlPanel extends StatefulWidget {
  const ModernControlPanel({super.key});

  @override
  State<ModernControlPanel> createState() => _ModernControlPanelState();
}

class _ModernControlPanelState extends State<ModernControlPanel> {
  bool isConnected = false;
  bool isBrushActive = false;
  bool isAutonomous = true;
  int frontDist = 45;
  int rightDist = 30;
  int leftDist = 30;
  double batteryLevel = 84.5;

  BluetoothConnection? connection;
  String _sonGonderilenKomut = "S";

  List<String> systemLogs = [];

  @override
  void initState() {
    super.initState();
    izinleriZorlaAl();
  }

  Future<void> izinleriZorlaAl() async {
    await [
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.location,
    ].request();
    addLog("İzinler kontrol edildi.");
  }

  void addLog(String message) {
    if (!mounted) return;
    setState(() {
      String time = "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}:${DateTime.now().second.toString().padLeft(2, '0')}";
      systemLogs.insert(0, "[$time] $message");
      if (systemLogs.length > 50) systemLogs.removeLast();
    });
  }

// --- YENİ VE AJAN BLUETOOTH LİSTELEME FONKSİYONU ---
  Future<void> _bluetoothCihazlariniListele() async {
    addLog("1. Tuşa basıldı, sistem uyanıyor...");

    try {
      // ADIM 1: BLUETOOTH AÇIK MI DİYE KONTROL ET (Hayat kurtaran kod)
      addLog("2. Bluetooth'un açık olup olmadığı kontrol ediliyor...");
      bool? isEnabled = await FlutterBluetoothSerial.instance.isEnabled;

      if (isEnabled == false || isEnabled == null) {
        addLog("UYARI: Bluetooth kapalı! Sistemden açması isteniyor...");
        // Kullanıcının önüne "Bluetooth'u aç" penceresi çıkarır
        bool? acildiMi = await FlutterBluetoothSerial.instance.requestEnable();
        if (acildiMi != true) {
          addLog("İPTAL: Bluetooth açılmadığı için işleme devam edilemiyor.");
          return; // İşlemi durdur
        }
      }

      // ADIM 2: EŞLEŞMİŞ CİHAZLARI ÇEK
      addLog("3. Telefon hafızasındaki cihazlar aranıyor...");
      List<BluetoothDevice> eslesmisCihazlar = await FlutterBluetoothSerial.instance.getBondedDevices();

      addLog("4. Toplam ${eslesmisCihazlar.length} eşleşmiş cihaz bulundu.");

      if (eslesmisCihazlar.isEmpty) {
        addLog("SORUN: Liste boş! Lütfen telefon ayarlarına gidip HC-06 ile eşleşin.");
        return;
      }

      // ADIM 3: EKRANA PENCEREYİ AÇ
      addLog("5. Arayüz penceresi ekrana çiziliyor...");
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            backgroundColor: const Color(0xFF161B22),
            title: const Text("Robotu Seçin", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: double.maxFinite,
              height: 300,
              child: ListView.builder(
                itemCount: eslesmisCihazlar.length,
                itemBuilder: (context, index) {
                  BluetoothDevice cihaz = eslesmisCihazlar[index];
                  return Card(
                    color: Colors.white10,
                    child: ListTile(
                      leading: const Icon(Icons.bluetooth, color: Colors.blueAccent),
                      title: Text(cihaz.name ?? "İsimsiz", style: const TextStyle(color: Colors.white)),
                      subtitle: Text(cihaz.address.toString(), style: const TextStyle(color: Colors.white54)),
                      onTap: () {
                        Navigator.pop(context);
                        _robotaBaglan(cihaz);
                      },
                    ),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                child: const Text("İPTAL", style: TextStyle(color: Colors.redAccent)),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          );
        },
      );

    } catch (e) {
      // ADIM 4: GİZLİ HATALARI YAKALA VE EKRANA BAS
      addLog("KRİTİK HATA DETAYI: $e");
      print("GİZLİ HATA: $e");
    }
  }
  Future<void> _robotaBaglan(BluetoothDevice cihaz) async {
    addLog("${cihaz.name} bağlanıyor...");
    try {
      connection = await BluetoothConnection.toAddress(cihaz.address);
      setState(() {
        isConnected = true;
      });
      addLog("BAĞLANTI BAŞARILI!");

      connection!.input!.listen((data) {
        // Veri okuma
      }).onDone(() {
        setState(() { isConnected = false; });
        addLog("Bağlantı koptu.");
      });

    } catch (e) {
      addLog("Bağlantı Hatası.");
    }
  }

  void _komutGonder(String komut) async {
    if (connection != null && connection!.isConnected) {
      connection!.output.add(ascii.encode(komut));
      await connection!.output.allSent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D1117), Color(0xFF161B22)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildRadarCard(),
              const Spacer(),
              _buildControlSection(),
              _buildTerminalMini(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("SMARTBIN-BOT", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              Text(isConnected ? "● BAĞLI" : "○ BAĞLI DEĞİL",
                  style: TextStyle(color: isConnected ? Colors.greenAccent : Colors.redAccent, fontSize: 10)),
            ],
          ),
          IconButton(
            icon: Icon(isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled, color: isConnected ? Colors.blueAccent : Colors.white24),
            onPressed: () => isConnected ? connection?.close() : _bluetoothCihazlariniListele(),
          ),
        ],
      ),
    );
  }

  Widget _buildRadarCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(25)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildModernSensorBar("SOL", leftDist, Colors.blueAccent),
          _buildModernSensorBar("ÖN", frontDist, Colors.greenAccent),
          _buildModernSensorBar("SAĞ", rightDist, Colors.orangeAccent),
        ],
      ),
    );
  }

  Widget _buildControlSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              Switch(value: isAutonomous, onChanged: (v) {
                setState(() => isAutonomous = v);
                _komutGonder(v ? "A" : "M");
              }),
              const Text("OTONOM", style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 20),
              Switch(value: isBrushActive, onChanged: (v) {
                setState(() => isBrushActive = v);
                _komutGonder(v ? "W" : "w");
              }),
              const Text("FIRÇA", style: TextStyle(color: Colors.white70)),
            ],
          ),
          Joystick(
            mode: JoystickMode.all,
            listener: (details) {
              String currentCmd = "S";
              if (details.y < -0.5) currentCmd = "F";
              else if (details.y > 0.5) currentCmd = "B";
              else if (details.x > 0.5) currentCmd = "R";
              else if (details.x < -0.5) currentCmd = "L";

              if (currentCmd != _sonGonderilenKomut) {
                _komutGonder(currentCmd);
                _sonGonderilenKomut = currentCmd;
                addLog("Yön: $currentCmd");
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModernSensorBar(String label, int dist, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 8),
        Container(height: 80, width: 25, decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(10))),
        Text("$dist cm", style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildTerminalMini() {
    return Container(
      height: 100,
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(15)),
      child: ListView.builder(
        itemCount: systemLogs.length,
        itemBuilder: (context, index) => Text(systemLogs[index], style: const TextStyle(color: Colors.greenAccent, fontSize: 10, fontFamily: 'monospace')),
      ),
    );
  }
}
