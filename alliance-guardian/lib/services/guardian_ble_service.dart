import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';

/// First foreground BLE transport for Alliance Guardian.
///
/// This provides discovery and service advertising only. It deliberately does
/// not claim authenticated pairing or background monitoring. Those must be
/// added and tested before the UI describes a session as protected.
class GuardianBleService {
  GuardianBleService({
    CentralManager? centralManager,
    PeripheralManager? peripheralManager,
  })  : _central = centralManager ?? CentralManager(),
        _peripheral = peripheralManager ?? PeripheralManager() {
    _central.discovered.listen((event) {
      if (!_disposed) {
        _discoveries.add(
          GuardianBleDevice(
            peripheral: event.peripheral,
            rssi: event.rssi,
          ),
        );
      }
    });
  }

  static final UUID serviceUuid = UUID.fromString(
    '7b8e0001-6a2f-4f3c-9d51-414c4c49414e',
  );
  static final UUID heartbeatUuid = UUID.fromString(
    '7b8e0003-6a2f-4f3c-9d51-414c4c49414e',
  );

  final CentralManager _central;
  final PeripheralManager _peripheral;
  final StreamController<GuardianBleDevice> _discoveries =
      StreamController<GuardianBleDevice>.broadcast();

  Stream<GuardianBleDevice> get discoveries => _discoveries.stream;
  BluetoothLowEnergyState get centralState => _central.state;
  BluetoothLowEnergyState get peripheralState => _peripheral.state;

  bool _advertising = false;
  bool _scanning = false;
  bool _disposed = false;
  GATTCharacteristic? _heartbeatCharacteristic;

  /// Requests the platform Bluetooth permissions exposed by the plugin.
  Future<bool> requestPermissions() async {
    // The plugin exposes authorize() on Android. On iOS, CoreBluetooth
    // presents its system authorization flow when the radio is first used.
    if (defaultTargetPlatform == TargetPlatform.android) {
      final centralAllowed = await _central.authorize();
      if (!centralAllowed) return false;
      return _peripheral.authorize();
    }
    return true;
  }

  /// Starts foreground scanning for Alliance Guardian service advertisements.
  Future<void> startScanning() async {
    if (_disposed) throw StateError('Guardian BLE service is disposed.');
    if (_central.state != BluetoothLowEnergyState.poweredOn) {
      throw StateError('Bluetooth is not powered on or is unavailable.');
    }
    if (_scanning) return;
    await _central.startDiscovery(serviceUUIDs: [serviceUuid]);
    _scanning = true;
  }

  Future<void> stopScanning() async {
    if (!_scanning) return;
    await _central.stopDiscovery();
    _scanning = false;
  }

  /// Starts a foreground GATT service and advertises only its public UUID.
  ///
  /// No group code, name, phone number, or session secret is broadcast.
  Future<void> startGuideAdvertisement() async {
    if (_disposed) throw StateError('Guardian BLE service is disposed.');
    if (_peripheral.state != BluetoothLowEnergyState.poweredOn) {
      throw StateError('Bluetooth is not powered on or is unavailable.');
    }
    if (_advertising) return;

    final characteristic = GATTCharacteristic.mutable(
      uuid: heartbeatUuid,
      properties: [
        GATTCharacteristicProperty.read,
        GATTCharacteristicProperty.write,
        GATTCharacteristicProperty.notify,
      ],
      permissions: [
        GATTCharacteristicPermission.read,
        GATTCharacteristicPermission.write,
      ],
      descriptors: const [],
    );

    final service = GATTService(
      uuid: serviceUuid,
      isPrimary: true,
      includedServices: const [],
      characteristics: [characteristic],
    );

    _heartbeatCharacteristic = characteristic;

    await _peripheral.addService(service);
    await _peripheral.startAdvertising(
      Advertisement(serviceUUIDs: [serviceUuid]),
    );
    _advertising = true;
  }

  Future<void> stopGuideAdvertisement() async {
    if (!_advertising) return;
    await _peripheral.stopAdvertising();
    await _peripheral.removeAllServices();
    _advertising = false;
    _heartbeatCharacteristic = null;
  }

  /// Stops foreground radio activity and closes event streams.
  Future<void> dispose() async {
    if (_disposed) return;
    await stopScanning();
    await stopGuideAdvertisement();
    _disposed = true;
    await _discoveries.close();
  }
}

class GuardianBleDevice {
  const GuardianBleDevice({
    required this.peripheral,
    required this.rssi,
  });

  final Peripheral peripheral;

  /// Raw RSSI in dBm. This is a signal indicator, not a distance in metres.
  final int rssi;
}
