import 'package:cloud_firestore/cloud_firestore.dart';

class UtilityRateService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const double defaultElectricRate = 12.0;
  static const double defaultWaterRate = 40.0;

  Future<double> getRate(String meterType) async {
    try {
      final doc =
          await _firestore.collection('utility_rates').doc(meterType).get();

      if (!doc.exists) {
        return _getDefaultRate(meterType);
      }

      final data = doc.data();
      final rate = data?['rate'];

      if (rate is int) return rate.toDouble();
      if (rate is double) return rate;

      return _getDefaultRate(meterType);
    } catch (_) {
      return _getDefaultRate(meterType);
    }
  }

  double _getDefaultRate(String meterType) {
    switch (meterType) {
      case 'electric':
        return defaultElectricRate;
      case 'water':
        return defaultWaterRate;
      default:
        return 0.0;
    }
  }
}