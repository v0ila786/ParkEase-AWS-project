import 'package:flutter/material.dart';
import 'package:park_ease/parking_slots.dart';
 // Import the ParkingSlotsScreen

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parking Slots App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: ParkingSlotsScreen(), // Set ParkingSlotsScreen as the home screen
    );
  }
}
