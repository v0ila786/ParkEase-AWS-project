import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'auth.dart';
import 'main.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    print('Firebase Initialized Successfully!');
  } catch (e) {
    print('Error initializing Firebase: $e');
  }
  runApp(const MyApp());
}


class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Park Ease Admin',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const SetPriceScreen(),
    );
  }
}

class SetPriceScreen extends StatefulWidget {
  const SetPriceScreen({Key? key}) : super(key: key);

  @override
  _SetPriceScreenState createState() => _SetPriceScreenState();
}

class _SetPriceScreenState extends State<SetPriceScreen> {
  String activeTab = "Set Price"; // Track the active tab
  final Map<String, String> slotPrices = {
    "Slot 1": "PKR ***",
    "Slot 2": "PKR ***",
    "Slot 3": "PKR ***",
  }; // Map to store prices dynamically

  final Map<String, int> slotPricesToSave = {
    "Slot 1": 0,
    "Slot 2": 0,
    "Slot 3": 0,
  }; // Map to store the prices for Firestore

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70.0),
        child: AppBar(
          leading: GestureDetector(
            onTap: () async {
              // Call the sign-out function
              await signOut();
              // After signing out, navigate to the LoginScreen
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => LoginScreen()),
              );
            },
            child: const Padding(
              padding: EdgeInsets.only(top: 12.0),
              child: Icon(Icons.power_settings_new, color: Colors.black),
            ),
          ),
          title: const Padding(
            padding: EdgeInsets.only(top: 10.0),
            child: Text(
              "Park Ease Admin View",
              style: TextStyle(
                color: Color(0xFF32384B),
                fontSize: 16,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          backgroundColor: const Color(0xFFF2E9E3),
          elevation: 2,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13.0, horizontal: 16),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Admin View",
                  style: TextStyle(
                    color: Color(0xFF383A3D),
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.48,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "View ParkEase users!",
                  style: TextStyle(
                    color: Color(0xFF616161),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _buildTabButton("Logs", activeTab == "Logs"),
                    const SizedBox(width: 8),
                    _buildTabButton("Set Price", activeTab == "Set Price"),
                  ],
                ),
                const SizedBox(height: 18),
                if (activeTab == "Logs") ...[
                  FutureBuilder(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .where('type', isEqualTo: 'user') // Filter to only fetch users where type is 'user'
                        .get(),
                    builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Text('Error: ${snapshot.error}'),
                        );
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(
                          child: Text(
                            'No users found.',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        );
                      }
                      final users = snapshot.data!.docs;
                      return Expanded(
                        child: ListView.builder(
                          itemCount: users.length,
                          itemBuilder: (context, index) {
                            final user = users[index];
                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8.0),
                              ),
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 8.0),
                              child: ListTile(
                                title: Text(
                                  user['email'] ?? 'Unknown Email',
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: Colors.brown[100],
                                  child: const Icon(Icons.email, color: Colors.brown),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  )
                ] else if (activeTab == "Set Price") ...[
                  _buildParkingSection(
                    context,
                    "Parking P1 View",
                    Colors.orange,
                    ["Slot 1", "Slot 2"], // Two slots in Parking P1 View
                  ),
                  const SizedBox(height: 0.1),
                  _buildParkingSection2(
                    context,
                    "Parking P2 View",
                    Colors.blue,
                    ["Slot 3"], // One slot in Parking P2 View
                  ),
                  const SizedBox(height: 5),
                  Center(
                    child: Container(
                      width: 390,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () {
                          // Save prices logic here
                          _savePricesf();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFA66943),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Save Prices',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            height: 1.43,
                            letterSpacing: 0.21,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ]),
        ),
      ),
    );
  }

  Widget _buildTabButton(String title, bool isSelected) {
    return Expanded(
      child: ElevatedButton(
        onPressed: () {
          setState(() {
            activeTab = title;
          });
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected ? Colors.white : Colors.grey[300],
          foregroundColor: isSelected ? Colors.black : Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          elevation: isSelected ? 4 : 0,
        ),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildParkingSection2(
      BuildContext context, String title, Color carColor, List<String> slots) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF383A3D),
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 0.4),
        const Text(
          "Set Starting Price of Slots per hour!",
          style: TextStyle(
            color: Color(0xFF616161),
            fontSize: 16,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 10),
        Column(
          children: slots.map((slot) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 20.0),
              child: Row(
                children: [
                  _buildPriceButton(context, slot, slotPrices[slot]!),
                  const SizedBox(width: 30),

                  _buildCarCard('assets/images/car.png'),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
  void _savePrices() {
    // Implement your logic to save prices here
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Prices saved successfully!'),
      ),
    );
  }

  Widget _buildParkingSection(
      BuildContext context, String title, Color carColor, List<String> slots) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF383A3D),
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 0.2),
        const Text(
          "Set Starting Price of Slots per hour!",
          style: TextStyle(
            color: Color(0xFF616161),
            fontSize: 16,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 20),
        Column(
          children: slots.map((slot) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 20.0),
              child: Row(
                children: [
                  _buildCarCard('assets/images/car.png'),
                  const SizedBox(width: 20),
                  _buildPriceButton(context, slot, slotPrices[slot]!),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCarCard(String imagePath) {
    return Container(
      width: 200,
      height: 98,
      decoration: BoxDecoration(
        color: const Color(0xFFD9CBB7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          imagePath,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildPriceButton(BuildContext context, String slot, String price) {
    return OutlinedButton.icon(
      onPressed: () {
        _showPriceInputDialog(context, slot);
      },
      //icon: const Icon(Icons.attach_money, color: Colors.black),
      label: Text(
        price,
        style: const TextStyle(fontSize: 16, color: Colors.black),
      ),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Color(0x7FA66943)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  void _showPriceInputDialog(BuildContext context, String slot) {
    final TextEditingController controller = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Set Price"),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: "Enter price (e.g. 100)"),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  slotPrices[slot] = "PKR ${controller.text}";
                  slotPricesToSave[slot] = int.parse(controller.text);
                });
                Navigator.of(context).pop();
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _savePricesf() async {
    try {
      final firestore = FirebaseFirestore.instance;
      slotPricesToSave.forEach((slot, price) async {
        await firestore.collection('SlotPrice').doc(slot).set({
          'slot': slot,
          'price': price,
        });
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prices saved successfully!'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving prices: $e'),
        ),
      );
    }
  }
}