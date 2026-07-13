import 'package:geocoding/geocoding.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:weatherapp_starter_project/controller/global_controller.dart';

class HeaderWidget extends StatelessWidget {
  const HeaderWidget({Key? key}) : super(key: key);

  Future<String> _getCity(double lat, double lon) async {
    final placemark = await placemarkFromCoordinates(lat, lon);
    final place = placemark.isNotEmpty ? placemark[0] : null;
    final locality = place?.locality?.trim();
    return (locality != null && locality.isNotEmpty)
        ? locality
        : "Unknown location";
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat("yMMMMd").format(DateTime.now());
    final globalController = Get.find<GlobalController>();

    return Obx(() {
      final lat = globalController.getLattitude().value;
      final lon = globalController.getLongitude().value;
      final isLoading = globalController.checkLoading().isTrue;

      return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(left: 20, right: 20),
            alignment: Alignment.topLeft,
            child: (isLoading || (lat == 0 && lon == 0))
                ? const Text(
                    "",
                    style: TextStyle(fontSize: 35, height: 2),
                  )
                : FutureBuilder<String>(
                    future: _getCity(lat, lon),
                    builder: (context, snapshot) {
                      final city = snapshot.data ?? "";
                      return Text(
                        city,
                        style: const TextStyle(fontSize: 35, height: 2),
                      );
                    },
                  ),
          ),
          Container(
            margin: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
            alignment: Alignment.topLeft,
            child: Text(
              date,
              style: TextStyle(
                  fontSize: 14, color: Colors.grey[700], height: 1.5),
            ),
          ),
        ],
      );
    });
  }
}
