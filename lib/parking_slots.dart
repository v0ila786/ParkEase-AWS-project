import 'package:flutter/material.dart';
import 'DynamoService.dart'; // Your DynamoService file

class ParkingSlotsScreen extends StatefulWidget {
  @override
  _ParkingSlotsScreenState createState() => _ParkingSlotsScreenState();
}

class _ParkingSlotsScreenState extends State<ParkingSlotsScreen> {
  final DynamoService _dynamoService = DynamoService();
  List<Map<String, dynamic>> _slots = [];

  @override
  void initState() {
    super.initState();
    fetchParkingSlots();
  }

  Future<void> fetchParkingSlots() async {
    final items = await _dynamoService.getParkingSlots();
    setState(() {
      _slots = items
          .map((item) => item.map((key, value) => MapEntry(key, value.s ?? value.n ?? value.boolValue)))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Parking Slots')),
      body: _slots.isEmpty
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
        itemCount: _slots.length,
        itemBuilder: (context, index) {
          final slot = _slots[index];
          final slotIndex = slot['index'] ?? 'Unknown'; // Fallback in case 'index' is missing
          final slotState = slot['state'] == '1' ? 'Occupied' : 'Available';

          return ListTile(
            title: Text('Slot Index: $slotIndex'),
            subtitle: Text('State: $slotState'),
            tileColor: slotState == 'Available' ? Colors.green[100] : Colors.red[100],
          );
        },
      ),
    );
  }
}
