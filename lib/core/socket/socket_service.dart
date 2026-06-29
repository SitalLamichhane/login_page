import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as io;

class SocketEvent {
  final String type;
  final dynamic data;

  const SocketEvent({
    required this.type,
    required this.data,
  });
}

class SocketService {
  SocketService._();

  static final SocketService instance = SocketService._();

  io.Socket? _socket;
  bool _isConnecting = false;
  String? _currentHotelId;
  String? _currentToken;
  String? _currentBaseUrl;

  final StreamController<SocketEvent> _eventController =
      StreamController<SocketEvent>.broadcast();

  Stream<SocketEvent> get events => _eventController.stream;

  bool get isConnected => _socket?.connected == true;

  void connect({
    required String baseUrl,
    required String token,
    required String hotelId,
  }) {
    final cleanBaseUrl = baseUrl.trim();
    final cleanToken = token.trim();
    final cleanHotelId = hotelId.trim();

    if (cleanBaseUrl.isEmpty || cleanToken.isEmpty || cleanHotelId.isEmpty) {
      print('Socket connect skipped: missing baseUrl/token/hotelId');
      return;
    }

    if (_isConnecting) {
      print('Socket connect skipped: already connecting');
      return;
    }

    final sameConnection =
        _socket != null &&
        _socket!.connected &&
        _currentBaseUrl == cleanBaseUrl &&
        _currentHotelId == cleanHotelId &&
        _currentToken == cleanToken;

    if (sameConnection) {
      print('Socket connect skipped: already connected with same credentials');
      return;
    }

    disconnect();

    _isConnecting = true;
    _currentBaseUrl = cleanBaseUrl;
    _currentHotelId = cleanHotelId;
    _currentToken = cleanToken;

    print('Socket connecting to: $cleanBaseUrl');
    print('Socket hotelId: $cleanHotelId');

    _socket = io.io(
      cleanBaseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(20)
          .setReconnectionDelay(1500)
          .setReconnectionDelayMax(5000)
          .setTimeout(20000)
          .setAuth({
            'token': cleanToken,
            'hotel_id': cleanHotelId,
          })
          .setExtraHeaders({
            'Authorization': 'Bearer $cleanToken',
            'hotel-id': cleanHotelId,
          })
          .setQuery({
            'token': cleanToken,
            'hotel_id': cleanHotelId,
          })
          .build(),
    );

    _socket!.onConnect((_) {
      _isConnecting = false;
      print('Socket connected: ${_socket!.id}');

      _socket!.emit('join_hotel', {
        'hotel_id': cleanHotelId,
      });

      _eventController.add(
        const SocketEvent(
          type: 'socket_connected',
          data: {'message': 'Socket connected'},
        ),
      );
    });

    _socket!.onDisconnect((reason) {
      _isConnecting = false;
      print('Socket disconnected: $reason');

      _eventController.add(
        SocketEvent(
          type: 'socket_disconnected',
          data: {'reason': reason.toString()},
        ),
      );
    });

    _socket!.onConnectError((error) {
      _isConnecting = false;
      print('Socket connect error: $error');

      _eventController.add(
        SocketEvent(
          type: 'socket_connect_error',
          data: {'error': error.toString()},
        ),
      );
    });

    _socket!.onError((error) {
      print('Socket error: $error');

      _eventController.add(
        SocketEvent(
          type: 'socket_error',
          data: {'error': error.toString()},
        ),
      );
    });

    _socket!.onReconnect((attempt) {
      print('Socket reconnected: $attempt');

      _socket!.emit('join_hotel', {
        'hotel_id': cleanHotelId,
      });

      _eventController.add(
        SocketEvent(
          type: 'socket_reconnected',
          data: {'attempt': attempt},
        ),
      );
    });

    _socket!.on('joined_hotel', (data) {
      print('Socket event: joined_hotel => $data');
      _eventController.add(SocketEvent(type: 'joined_hotel', data: data));
    });

    // OLD backend event names
    _socket!.on('order_created', (data) {
      print('Socket event: order_created => $data');
      _eventController.add(SocketEvent(type: 'order_created', data: data));
    });

    _socket!.on('order_updated', (data) {
      print('Socket event: order_updated => $data');
      _eventController.add(SocketEvent(type: 'order_updated', data: data));
    });

    _socket!.on('table_updated', (data) {
      print('Socket event: table_updated => $data');
      _eventController.add(SocketEvent(type: 'table_updated', data: data));
    });

    // NEW backend event names from your React code
    _socket!.on('order:new', (data) {
      print('Socket event: order:new => $data');
      _eventController.add(SocketEvent(type: 'order_created', data: data));
    });

    _socket!.on('order:status', (data) {
      print('Socket event: order:status => $data');
      _eventController.add(SocketEvent(type: 'order_updated', data: data));
    });

    _socket!.on('notification', (data) {
      print('Socket event: notification => $data');
      _eventController.add(SocketEvent(type: 'notification', data: data));
    });

    _socket!.connect();
  }

  void emit(String event, dynamic data) {
    if (_socket?.connected == true) {
      print('Socket emit: $event => $data');
      _socket!.emit(event, data);
    } else {
      print('Socket emit skipped: not connected');
    }
  }

  void disconnect() {
    _isConnecting = false;
    _currentBaseUrl = null;
    _currentHotelId = null;
    _currentToken = null;

    if (_socket != null) {
      print('Socket disconnecting');

      _socket!.off('connect');
      _socket!.off('disconnect');
      _socket!.off('connect_error');
      _socket!.off('error');
      _socket!.off('reconnect');
      _socket!.off('joined_hotel');
      _socket!.off('order_created');
      _socket!.off('order_updated');
      _socket!.off('table_updated');
      _socket!.off('order:new');
      _socket!.off('order:status');
      _socket!.off('notification');

      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
    }
  }

  void dispose() {
    disconnect();
    if (!_eventController.isClosed) {
      _eventController.close();
    }
  }
}