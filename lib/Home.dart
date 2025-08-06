import 'dart:async';
import 'package:aws_dynamodb_api/dynamodb-2012-08-10.dart' as dynamo;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:park_ease/DynamoService.dart';
import 'package:park_ease/auth.dart';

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
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: HomeScreen(documentId: '',),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HomeScreen extends StatefulWidget {
  String documentId;
  HomeScreen({super.key, required this.documentId}); // Accept the mode in the constructor

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  Future<List<Map<String, dynamo.AttributeValue>>>? parkingSlotsFuture;
  late Timer _timer;
  String slotStatus = 'Available'; // Default status
  Color slotColor = Color(0x7F43A66C); // Default color for available slot
  late Map<String, int> slotPrices = {};

  DynamoService dynamoService = DynamoService();

  Future<List<Map<String, dynamic>>> getBookedSlots() async {
    CollectionReference users = FirebaseFirestore.instance.collection('users');
    try {
      QuerySnapshot querySnapshot = await users.where('slotStatus', isEqualTo: 'Booked').get();

      if (querySnapshot.docs.isEmpty) {
        return []; // No booked slots found
      } else {
        List<Map<String, dynamic>> bookedSlots = querySnapshot.docs.map((doc) {
          return {
            'slotIndex': doc['slotIndexBooked'],  // Get the booked slot index
            'status': doc['slotStatus'],  // Get the status
          };
        }).toList();

        return bookedSlots;
      }
    } catch (e) {
      print("Error retrieving booked slots: $e");
      return [];
    }
  }

  Future<void> _getPrices() async {
    try {
      final firestore = FirebaseFirestore.instance;

      // Mapping indices to slot names
      Map<int, String> slotIndexToName = {
        0: 'Slot 1',
        1: 'Slot 2',
        2: 'Slot 3',
      };

      // Fetch the specific documents for Slot 1, Slot 2, and Slot 3
      for (int i = 0; i < 3; i++) {
        final slotName = slotIndexToName[i]!;  // Get the corresponding slot name
        final slotDoc = await firestore.collection('SlotPrice').doc(slotName).get();

        if (slotDoc.exists) {
          int price = slotDoc['price'];
          setState(() {
            slotPrices[slotName] = price;  // Save price in the slotPrices map
          });
          print('Slot: $slotName, Price: $price');
        } else {
          print('$slotName document not found.');
        }
      }
    } catch (e) {
      print('Error retrieving prices: $e');
    }
  }


  @override
  void initState() {
    super.initState();
    parkingSlotsFuture = dynamoService.getParkingSlots();
    _getPrices();
    // Set up a timer to fetch updates every 10 seconds
    _timer = Timer.periodic(Duration(seconds: 60), (timer) {
      setState(() {
        parkingSlotsFuture = dynamoService.getParkingSlots(); // Refresh data
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel(); // Cancel the timer when the screen is disposed
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(
            50), // Adjust the height of the AppBar if needed
        child: AppBar(
          //backgroundColor: Color(0x7FA66943),
          title: Padding(
            padding: const EdgeInsets.only(
                left: 8.0, top: 0.0, bottom: 0.0), // Custom padding
            child: Align(
              alignment: Alignment.centerLeft, // Aligns the title to the left
              child: Text(
                '🚗 Park Ease',
                style: TextStyle(
                  fontWeight: FontWeight.w600, // Makes the text bold
                  fontSize: 24, // Adjust the font size if needed
                  fontFamily: 'Poppins', // Use your desired font
                ),
              ),
            ),
          ),
          toolbarHeight: 90, // Adjust the height of the AppBar if needed
          elevation: 0, // Removes AppBar shadow for a cleaner look
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(
                    color: Color(0x4C4A4A4A), width: 2.0), // Bottom border
              ),
            ),
          ),
        ),
      ),
      body: buildHomepage(),
    );
  }
  Widget buildHomepage() {
    return Form(
      key: _formKey,
      child: Padding(
        padding: const EdgeInsets.only(top: 26, left: 24, right: 2),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Static Heading
              buildHeading('Parking P1 View', 'View all slots to check availability!'),
              SizedBox(height: 22),

              // Dynamic Slots for P1
              FutureBuilder<List<Map<String, dynamo.AttributeValue>>>(
                future: parkingSlotsFuture, // Fetch the parking slots
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(child: Text('No Parking Slots Available'));
                  } else {
                    final parkingSlots = snapshot.data!;
                    final p1Slots = parkingSlots
                        .where((slot) => int.parse(slot['index']!.n!) < 2) // Filter P1 slots
                        .toList();

                    return FutureBuilder<List<Map<String, dynamic>>>(
                      future: dynamoService.getParkingSlotDuration(), // Fetch the duration
                      builder: (context, durationSnapshot) {
                        if (durationSnapshot.connectionState == ConnectionState.waiting) {
                          return Center(child: CircularProgressIndicator());
                        } else if (durationSnapshot.hasError) {
                          return Center(child: Text('Error: ${durationSnapshot.error}'));
                        } else if (!durationSnapshot.hasData || durationSnapshot.data!.isEmpty) {
                          return Center(child: Text('No Parking Slot Durations Available'));
                        } else {
                          final slotDurations = durationSnapshot.data!;

                          return Column(
                            children: p1Slots.map((slot) {
                              final slotState = int.parse(slot['state']!.n!);
                              String durationText = 'Timer: 00:00'; // Default duration

                              // If the slot is occupied, find the duration
                              if (slotState == 0) {
                                final matchingSlotDuration = slotDurations.firstWhere(
                                      (duration) => duration['slotIndex'] == slot['index']!.n!,
                                  orElse: () => {'durationFormatted': '00:00'},
                                );
                                durationText = matchingSlotDuration['durationFormatted'] ?? '00:00';
                              }

                              // Debug: Print the durationText to see if it's valid
                              print('Duration for Slot ${slot['index']!.n!}: $durationText');

                              // Calculate price based on slot status
                              String priceText = 'Rs ${slotPrices['Slot 1'] ?? 100}'; // Default to 100 for Slot 1

                              if (slotState == 0) {
                                // Debug: Check if the slotPrice is being fetched correctly
                                print('Price for Slot 1: Rs ${slotPrices['Slot 1']}');

                                // Split duration into hours, minutes, and seconds
                                final durationParts = durationText.split(':');
                                int hours = int.parse(durationParts[0]);
                                int minutes = int.parse(durationParts[1]);
                                double seconds = double.parse(durationParts[2].split('.')[0]);

                                // Convert everything into hours as a decimal (minutes and seconds included)
                                double totalHours = hours + (minutes / 60) + (seconds / 3600);

                                // Debug: Print the total hours as a decimal
                                print('Total Hours (Decimal): $totalHours');

                                // Calculate price for occupied slot based on total hours
                                double calculatedPrice = (slotPrices['Slot 1'] ?? 100) * totalHours;

                                // Debug: Print the calculated price
                                print('Calculated price for slot ${slot['index']!.n!}: Rs $calculatedPrice');

                                priceText = 'Rs ${calculatedPrice.toStringAsFixed(2)}';  // Show the calculated price
                              }

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 15),
                                child: buildParkingSlot(
                                  status: slotState == 1 ? slotStatus : 'Occupied',
                                  timer: slotState == 0 ? durationText : 'Park your car here', // Display the duration here
                                  price: slotState == 0 ? priceText: priceText + '/hr',  // Show the calculated price
                                  backgroundColor: slotState == 1 ? Color(0x7F43A66C) : Color(0x7FA66943),
                                  carImage: slotState == 0 ? 'assets/images/car.png' : null,
                                ),
                              );
                            }).toList(),
                          );
                        }
                      },
                    );
                  }
                },
              ),
              SizedBox(height: 36),

              // Static Heading
              buildHeading('Parking P2 View', 'View all slots to check availability!'),
              SizedBox(height: 16),

              // Dynamic Available Slot for P2
            FutureBuilder<List<Map<String, dynamo.AttributeValue>>>(
              future: parkingSlotsFuture, // Fetch the parking slots
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(child: Text('No Parking Slots Available'));
                } else {
                  final parkingSlots = snapshot.data!;
                  final slot = parkingSlots.firstWhere(
                        (slot) => int.parse(slot['index']!.n!) == 2, // Find the slot with index 2
                  );

                  if (slot == null) {
                    return Center(child: Text('Slot 2 is not available'));
                  }

                  return FutureBuilder<List<Map<String, dynamic>>>(
                    future: dynamoService.getParkingSlotDuration(), // Fetch the duration
                    builder: (context, durationSnapshot) {
                      if (durationSnapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator());
                      } else if (durationSnapshot.hasError) {
                        return Center(child: Text('Error: ${durationSnapshot.error}'));
                      } else if (!durationSnapshot.hasData || durationSnapshot.data!.isEmpty) {
                        return Center(child: Text('No Parking Slot Durations Available'));
                      } else {
                        final slotDurations = durationSnapshot.data!;
                        final slotState = int.parse(slot['state']!.n!);
                        String durationText = 'Timer: 00:00'; // Default duration

                        // If the slot is occupied, find the duration
                        if (slotState == 0) {
                          final matchingSlotDuration = slotDurations.firstWhere(
                                (duration) => duration['slotIndex'] == slot['index']!.n!,
                            orElse: () => {'durationFormatted': '00:00'},
                          );
                          durationText = matchingSlotDuration['durationFormatted'] ?? '00:00';
                        }

                        // Debug: Print the durationText to verify correctness
                        print('Duration for Slot 2: $durationText');

                        // Calculate price based on slot status
                        String priceText = 'Rs ${slotPrices['Slot 2'] ?? 150}'; // Default to 150 for Slot 2

                        if (slotState == 0) {
                          // Debug: Print slot price fetching
                          print('Price for Slot 2: Rs ${slotPrices['Slot 2']}');

                          // Split duration into hours, minutes, and seconds
                          final durationParts = durationText.split(':');
                          int hours = int.parse(durationParts[0]);
                          int minutes = int.parse(durationParts[1]);
                          double seconds = double.parse(durationParts[2].split('.')[0]);

                          // Convert everything into hours as a decimal
                          double totalHours = hours + (minutes / 60) + (seconds / 3600);

                          // Debug: Print the total hours as a decimal
                          print('Total Hours (Decimal): $totalHours');

                          // Calculate price for occupied slot based on total hours
                          double calculatedPrice = (slotPrices['Slot 2'] ?? 150) * totalHours;

                          // Debug: Print the calculated price
                          print('Calculated price for Slot 2: Rs $calculatedPrice');

                          priceText = 'Rs ${calculatedPrice.toStringAsFixed(2)}'; // Show the calculated price
                        }

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 15),
                          child: buildParkingSlot(
                            status: slotState == 1 ? 'Available' : 'Occupied',
                            timer: slotState == 0 ? durationText : 'Park your car here',
                            price: slotState == 0 ? priceText : priceText + '/hr',
                            backgroundColor: slotState == 1 ? Color(0x7F43A66C) : Color(0x7FA66943),
                            carImage: slotState == 0 ? 'assets/images/car.png' : null,
                          ),
                        );
                      }
                    },
                  );
                }
              },
            ),

            SizedBox(height: 24),

              // Summary Row
              buildSummaryRow(
                label: 'Total number of cars in the lot',
                value: '01', // Update dynamically if needed
              ),
              SizedBox(height: 8),

              Text(
                'Pay by cash while exiting!',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w500,
                ),
              ),

              SizedBox(height: 26),

              // Sign-Out Button
              buildSignOutButton(),
            ],
          ),
        ),
      ),
    );
  }

// Heading Builder
  Widget buildHeading(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Color(0xFF383A3D),
            fontSize: 24,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            letterSpacing: -0.48,
          ),
        ),
        Text(
          subtitle,
          style: TextStyle(
            color: Color(0xFF616161),
            fontSize: 14,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w400,
            letterSpacing: -0.28,
          ),
        ),
      ],
    );
  }

// Parking Slot Builder
  Widget buildParkingSlot({
    required String status,
    required String timer,
    required String price,
    required Color backgroundColor,
    String? carImage, // Nullable parameter for the car image
  }) {
    return GestureDetector(
      onTap: () {
        // Show the dialog box if the slot is available
        //_showBookingDialog(); // Use the appropriate arguments as needed
      },
      child: Transform.translate(
        offset: Offset(-40, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DottedBorder(
              borderType: BorderType.RRect,
              radius: Radius.circular(12),
              color: Color(0xFF160F0F),
              dashPattern: [12, 12],
              strokeWidth: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 215,
                  height: 110,
                  color: backgroundColor,
                  child: Transform(
                    transform: Matrix4.identity()..translate(0.0, 0.0),
                    child: carImage != null
                        ? Container(
                      decoration: BoxDecoration(
                        image: DecorationImage(
                          image: AssetImage(carImage), // Display the car image if slot is occupied
                          fit: BoxFit.contain,
                        ),
                      ),
                    )
                        : Container(), // If slot is available, show an empty container
                  ),
                ),
              ),
            ),
            SizedBox(width: 35),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status, // Display "Booked" or "Available"
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 24,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.48,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    timer, // Display the timer if available
                    style: TextStyle(
                      color: Color(0xFF616161),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.28,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    price, // Display the price for the slot
                    style: TextStyle(
                      color: Color(0xFF616161),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.28,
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

  void _showBookingDialog(String slotIndex) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Confirm Booking"),
          content: Text("Do you want to book this slot?"),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              style: TextButton.styleFrom(
                foregroundColor: Color(0x7FA66943), // Change color of Cancel button (text color)
              ),
              child: Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                // Update status to "Booked" and change the color
                setState(() {
                  slotStatus = 'Occupied'; // Update status
                  slotColor = Color(0xFFA66943); // Change color to indicate booked
                });

                Navigator.of(context).pop(); // Close the dialog
                _confirmBooking(slotIndex); // Pass the slot index to confirm booking
              },
              style: TextButton.styleFrom(
                foregroundColor: Color(0x7FA66943), // Change color of Confirm button (text color)
              ),
              child: Text("Confirm"),
            ),
          ],
        );
      },
    );
  }

  void _confirmBooking(String slotIndex) async {
    print("Slot booked successfully");

    // Reset all slots to "Available" in Firestore
    String userDocumentId = widget.documentId; // Get the user's document ID
    CollectionReference users = FirebaseFirestore.instance.collection('users');

    try {
      // Reset other slots for the user
      await users.doc(userDocumentId).update({
        'slotIndexBooked': null, // Reset the previously booked slot index
        'slotStatus': 'Available', // Reset status
      });

      // Update the selected slot as booked in Firestore
      await users.doc(userDocumentId).update({
        'slotIndexBooked': slotIndex, // Set the index of the booked slot
        'slotStatus': 'Booked', // Set the status to booked
      });

      // Update the local state for the P2 slot specifically
      if (slotIndex == '2') {
        setState(() {
          slotStatus = 'Booked'; // Update status for P2
          slotColor = Color(0xFFA66943); // Change color for P2 booked slot
        });
      }

      print("User's slot booking information updated successfully in Firestore");
      print("Slot: $slotIndex");
      print("Slot Status: " + slotStatus);
    } catch (e) {
      print("Failed to update user's booking in Firestore: $e");
    }
  }



  Widget buildParkingSlotP2({
    required String status,
    required String timer,
    required String price,
    required Color backgroundColor,
    required String imagePath, // Define imagePath as a parameter
    required bool isAvailable, // Add a flag to check if the slot is available
  }) {
    const String slotIndex = '2'; // Fixed slot index for this slot

    return GestureDetector(
      onTap: () {
        if (isAvailable) {
          // Use the existing show booking dialog
          _showBookingDialog(slotIndex);
        }
      },
      child: Transform.translate(
        offset: Offset(0, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end, // Align the slot to the right
          children: [
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 24,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.48,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    timer,
                    style: TextStyle(
                      color: Color(0xFF616161),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.28,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    price,
                    style: TextStyle(
                      color: Color(0xFF616161),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.28,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 48),
            Transform.translate(
              offset: Offset(40, 0),
              child: DottedBorder(
                borderType: BorderType.RRect,
                radius: Radius.circular(12),
                color: Color(0xFF160F0F),
                dashPattern: [12, 12],
                strokeWidth: 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 215,
                    height: 110,
                    color: backgroundColor,
                    child: Center(
                      child: imagePath.isNotEmpty
                          ? Transform(
                        transform: Matrix4.rotationY(3.14159), // Flip only the image
                        alignment: Alignment.center,
                        child: Image.asset(
                          imagePath,
                          fit: BoxFit.contain,
                        ),
                      )
                          : Container(), // Empty container if no image
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


// Summary Row Builder
  Widget buildSummaryRow({required String label, required String value}) {
    return Container(
      width: 304,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.black,
              fontSize: 16,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: Color(0xFFA66943),
              fontSize: 16,
              fontFamily: 'Lexend',
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

// Sign Out Button Builder
  Widget buildSignOutButton() {
    return Padding(
      padding: const EdgeInsets.only(right: 24),
      child: Container(
        width: 500,
        child: ElevatedButton(
          onPressed: () async {
            // Sign out first
            await signOut();

            // Then navigate to LoginScreen
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => LoginScreen()), // Navigate to LoginScreen
            );
          },
          style: ElevatedButton.styleFrom(
            side: BorderSide(
              width: 2,
              color: Color(0xFFA66943),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            'Sign Out',
            style: TextStyle(
              color: Color(0xFFA66943),
              fontSize: 16,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
