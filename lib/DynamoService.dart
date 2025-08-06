import 'package:aws_dynamodb_api/dynamodb-2012-08-10.dart' as dynamo;

class DynamoService {
  final dynamo.DynamoDB service = dynamo.DynamoDB(
    region: 'ap-south-1', // Replace with your AWS region
    credentials: dynamo.AwsClientCredentials(
      accessKey: '', // Replace with your AWS Access Key
      secretKey: '', // Replace with your AWS Secret Key
    ),
  );

  /// Fetch all parking slots
  Future<List<Map<String, dynamo.AttributeValue>>> getParkingSlots() async {
    try {
      // List of indexes to fetch (slots 0, 1, 2)
      final slotIndexes = ['0', '1', '2'];
      List<Map<String, dynamo.AttributeValue>> recentSlots = [];

      for (String index in slotIndexes) {
        final result = await service.query(
          tableName: 'ParkingSystemNew', // DynamoDB table name
          keyConditionExpression: '#type = :type AND begins_with(#indexTimestamp, :index)',
          expressionAttributeNames: {
            '#type': 'type',
            '#indexTimestamp': 'index#timestamp',
          },
          expressionAttributeValues: {
            ':type': dynamo.AttributeValue(s: 'slot'),
            ':index': dynamo.AttributeValue(s: index),
          },
          limit: 1, // Fetch only the most recent item
          scanIndexForward: false, // Sort in descending order to get the latest data
        );

        // Log the result for debugging
        print('Fetched result for slot index $index: ${result.items}');

        // Add the most recent slot data to the list
        if (result.items != null && result.items!.isNotEmpty) {
          recentSlots.add(result.items!.first);
        }
      }

      // Log the final list of recent slots
      print('Recent slots fetched: $recentSlots');

      return recentSlots;
    } catch (e) {
      print('Error fetching parking slots: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getParkingSlotDuration() async {
    try {
      // List of indexes to fetch (slots 0, 1, 2)
      final slotIndexes = ['0', '1', '2'];
      List<Map<String, dynamic>> slotDurations = [];

      for (String index in slotIndexes) {
        // Query to get the last two state changes for the given slot
        final result = await service.query(
          tableName: 'ParkingSystemNew', // DynamoDB table name
          keyConditionExpression: '#type = :type AND begins_with(#indexTimestamp, :index)',
          expressionAttributeNames: {
            '#type': 'type',
            '#indexTimestamp': 'index#timestamp',
          },
          expressionAttributeValues: {
            ':type': dynamo.AttributeValue(s: 'slot'),
            ':index': dynamo.AttributeValue(s: index),
          },
          scanIndexForward: false, // Sort in descending order to get the latest states first
          limit: 2, // Fetch the last two state changes
        );

        // Log the raw result for debugging
        print('Fetched result for slot index $index: ${result.items}');

        if (result.items != null && result.items!.length == 2) {
          // Extract the timestamps of the last two state changes
          final stateChange1 = result.items![0];
          final stateChange2 = result.items![1];

          final timestamp1 = stateChange1['timestamp']?.s;
          final timestamp2 = stateChange2['timestamp']?.s;

          if (timestamp1 != null && timestamp2 != null) {
            // Parse timestamps to DateTime
            final time1 = DateTime.parse(timestamp1);
            final time2 = DateTime.parse(timestamp2);

            // Calculate the duration between the two timestamps
            final duration = time1.difference(time2);

            // Log the duration for debugging
            print('Duration for slot index $index: $duration');

            // Add the result with duration to the list
            slotDurations.add({
              'slotIndex': index,
              'durationInSeconds': duration.inSeconds,
              'durationFormatted': duration.toString(),
            });
          }
        }
      }

      // Log the final list of slot durations
      print('Slot durations fetched: $slotDurations');

      return slotDurations;
    } catch (e) {
      print('Error fetching parking slot durations: $e');
      return [];
    }
  }




  /// Insert a new item into the table
  Future<void> insertNewItem(Map<String, dynamo.AttributeValue> dbData) async {
    try {
      // Prepare the correct data for DynamoDB
      Map<String, Map<String, String>> correctedData = {};

      dbData.forEach((key, value) {
        if (value.s != null) {
          // Correctly extract string values from AttributeValue
          correctedData[key] = {'type': 'String', 'value': value.s!};
        } else if (value.n != null) {
          // Correctly extract number values from AttributeValue
          correctedData[key] = {'type': 'Number', 'value': value.n!};
        } else {
          print('Unknown type for $key');
          correctedData[key] = {'type': 'Unknown', 'value': 'null'};
        }
      });

      // Debugging: Print the corrected data
      print('Corrected Data to DynamoDB: $correctedData');

      // Perform the putItem operation
      await service.putItem(
        item: dbData,  // Use the corrected data here
        tableName: 'ParkingSystemNew', // Your DynamoDB table name
      );

      print('Item inserted successfully into DynamoDB');
    } catch (e) {
      print('Error inserting new item into DynamoDB: $e');
      print('Failed Data:');
      dbData.forEach((key, value) {
        print('$key: $value');
      });
    }
  }





  /// Fetch slot details by index and timestamp
  Future<Map<String, dynamo.AttributeValue>?> getSlotDetails(
      String index, String timestamp) async {
    try {
      final result = await service.getItem(
        tableName: 'ParkingSystemNew',
        key: {
          'type': dynamo.AttributeValue(s: 'slot'),
          'index#timestamp': dynamo.AttributeValue(s: '$index#$timestamp'),
        },
      );
      return result.item;
    } catch (e) {
      print('Error fetching slot details: $e');
      return null;
    }
  }
}

