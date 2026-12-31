import 'dart:async';
import 'guardian_crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';

/// Foreground BLE transport with authenticated, encrypted heartbeat frames.
class GuardianBleService {
  GuardianBleService({CentralManager? centralManager, PeripheralManager? peripheralManager})
      : _central = centralManager ?? CentralManager(),
        _peripheral = peripheralManager ?? PeripheralManager() {
    _central.discovered.listen((event) {
      if (!_disposed) _discoveries.add(GuardianBleDevice(peripheral: event.peripheral, rssi: event.rssi));
    });
    _peripheral.characteristicWriteRequested.listen((event) async {
      if (event.characteristic.uuid != heartbeatUuid) return;
      final value = event.request.value;
      final crypto = _cryptoSession;
      if (crypto != null) {
        try {
          if (await crypto.verifyHeartbeat(value)) {
            _lastHeartbeat = DateTime.now();
            if (!_heartbeats.isClosed) _heartbeats.add(_lastHeartbeat!);
          }
        } catch (_) {
          // Invalid/authentication-failed frames never refresh the watchdog.
        }
      }
      await _peripheral.respondWriteRequest(event.request);
    });
  }

  static final UUID serviceUuid = UUID.fromString('7b8e0001-6a2f-4f3c-9d51-414c4c49414e');
  static final UUID heartbeatUuid = UUID.fromString('7b8e0003-6a2f-4f3c-9d51-414c4c49414e');
  static const int heartbeatMarker = GuardianCryptoSession.heartbeatMarker;

  final CentralManager _central;
  final PeripheralManager _peripheral;
  final StreamController<GuardianBleDevice> _discoveries = StreamController<GuardianBleDevice>.broadcast();
  final StreamController<DateTime> _heartbeats = StreamController<DateTime>.broadcast();

  Stream<GuardianBleDevice> get discoveries => _discoveries.stream;
  Stream<DateTime> get heartbeats => _heartbeats.stream;
  DateTime? get lastHeartbeat => _lastHeartbeat;
  BluetoothLowEnergyState get centralState => _central.state;
  BluetoothLowEnergyState get peripheralState => _peripheral.state;

  bool _advertising = false, _scanning = false, _disposed = false;
  Peripheral? _connectedPeripheral;
  GATTCharacteristic? _remoteHeartbeatCharacteristic;
  DateTime? _lastHeartbeat;
  GuardianCryptoSession? _cryptoSession;

  /// Installs a one-session secret transferred out-of-band by the users.
  void configureSession(String pairingBundle) {
    _cryptoSession = GuardianCryptoSession.fromPairingBundle(pairingBundle);
    _lastHeartbeat = null;
  }

  void clearSession() {
    _cryptoSession = null;
    _lastHeartbeat = null;
  }

  Future<bool> requestPermissions() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final centralAllowed = await _central.authorize();
      if (!centralAllowed) return false;
      return _peripheral.authorize();
    }
    // CoreBluetooth prompts on first use on iOS.
    return true;
  }

  Future<void> startScanning() async {
    if (_disposed) throw StateError('Guardian BLE service is disposed.');
    if (_central.state != BluetoothLowEnergyState.poweredOn) throw StateError('Bluetooth is not powered on or unavailable.');
    if (_scanning) return;
    await _central.startDiscovery(serviceUUIDs: [serviceUuid]);
    _scanning = true;
  }

  Future<void> stopScanning() async {
    if (!_scanning) return;
    await _central.stopDiscovery();
    _scanning = false;
  }

  Future<void> connectToGuide(Peripheral peripheral) async {
    if (_disposed) throw StateError('Guardian BLE service is disposed.');
    await stopScanning();
    if (_cryptoSession == null) throw StateError('أدخل رمز الربط الذي أنشأه المرشد أولاً.');
    await _central.connect(peripheral);
    // A protected heartbeat is 38 bytes, larger than the default 20-byte
    // ATT payload. Negotiate MTU on Android and verify the platform's limit
    // before attempting any encrypted writes (iOS reports its write limit).
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _central.requestMTU(peripheral, mtu: 64);
    }
    final maxWriteLength = await _central.getMaximumWriteLength(
      peripheral,
      type: GATTCharacteristicWriteType.withResponse,
    );
    if (maxWriteLength < GuardianCryptoSession.heartbeatFrameLength) {
      await _central.disconnect(peripheral);
      throw StateError('اتصال البلوتوث لا يدعم حجم رسالة التشفير المطلوبة. حدّث MTU أو جرّب جهازاً آخر.');
    }
    final services = await _central.discoverGATT(peripheral);
    GATTCharacteristic? heartbeat;
    for (final service in services) {
      if (service.uuid != serviceUuid) continue;
      for (final characteristic in service.characteristics) {
        if (characteristic.uuid == heartbeatUuid) { heartbeat = characteristic; break; }
      }
    }
    if (heartbeat == null) {
      await _central.disconnect(peripheral);
      throw StateError('لم نعثر على قناة الاتصال الخاصة بـ Alliance Guardian.');
    }
    _connectedPeripheral = peripheral;
    _remoteHeartbeatCharacteristic = heartbeat;
  }

  /// Reads radio signal strength for the active BLE connection (dBm).
  Future<int> readConnectedRssi() async {
    final peripheral = _connectedPeripheral;
    if (peripheral == null) throw StateError('لا يوجد اتصال بالمرشد.');
    return _central.readRSSI(peripheral);
  }

  Future<void> sendHeartbeat() async {
    final peripheral = _connectedPeripheral;
    final characteristic = _remoteHeartbeatCharacteristic;
    if (peripheral == null || characteristic == null) throw StateError('لا يوجد اتصال بالمرشد.');
    final crypto = _cryptoSession;
    if (crypto == null) throw StateError('جلسة التشفير غير مهيأة.');
    final encryptedFrame = await crypto.encryptHeartbeat();
    await _central.writeCharacteristic(peripheral, characteristic,
      value: encryptedFrame,
      type: GATTCharacteristicWriteType.withResponse);
  }

  Future<void> disconnectGuide() async {
    final peripheral = _connectedPeripheral;
    if (peripheral != null) await _central.disconnect(peripheral);
    _connectedPeripheral = null;
    _remoteHeartbeatCharacteristic = null;
  }

  Future<void> startGuideAdvertisement() async {
    if (_disposed) throw StateError('Guardian BLE service is disposed.');
    if (_peripheral.state != BluetoothLowEnergyState.poweredOn) throw StateError('Bluetooth is not powered on or unavailable.');
    if (_advertising) return;
    final characteristic = GATTCharacteristic.mutable(
      uuid: heartbeatUuid,
      properties: [GATTCharacteristicProperty.write],
      permissions: [GATTCharacteristicPermission.write],
      descriptors: const [],
    );
    final service = GATTService(uuid: serviceUuid, isPrimary: true,
      includedServices: const [], characteristics: [characteristic]);
    await _peripheral.addService(service);
    await _peripheral.startAdvertising(Advertisement(serviceUUIDs: [serviceUuid]));
    _advertising = true;
  }

  Future<void> stopGuideAdvertisement() async {
    if (!_advertising) return;
    await _peripheral.stopAdvertising();
    await _peripheral.removeAllServices();
    _advertising = false;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    await stopScanning();
    await disconnectGuide();
    await stopGuideAdvertisement();
    clearSession();
    _disposed = true;
    await _discoveries.close();
    await _heartbeats.close();
  }
}

class GuardianBleDevice {
  const GuardianBleDevice({required this.peripheral, required this.rssi});
  final Peripheral peripheral;
  /// Signal strength only; not a distance measurement.
  final int rssi;
}
