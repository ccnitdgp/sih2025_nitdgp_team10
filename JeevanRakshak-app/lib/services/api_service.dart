import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:path_provider/path_provider.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late Dio _dio;
  late PersistCookieJar _cookieJar;

  // Variable to store the token in memory
  String? _authToken;

  // Variable to store the current patient data
  Map<String, dynamic>? _currentPatient;

  // Check your IP match
  static const String _baseUrl = 'http://172.16.88.227:3030/api';

  ApiService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Add Interceptor to inject Token if available
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // If we have a token, add it to the header
          if (_authToken != null) {
            options.headers['Authorization'] = 'Bearer $_authToken';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          // Debugging: Print error details
          print("API Error: ${e.response?.statusCode} - ${e.response?.data}");
          return handler.next(e);
        },
      ),
    );
  }

  Future<void> init() async {
    Directory appDocDir = await getApplicationDocumentsDirectory();
    String appDocPath = appDocDir.path;

    _cookieJar = PersistCookieJar(
      storage: FileStorage("$appDocPath/.cookies/"),
    );

    _dio.interceptors.add(CookieManager(_cookieJar));

    // Enable logging to debug requests
    _dio.interceptors.add(
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        requestHeader: true, // Check if Cookie/Auth header is being sent
      ),
    );
  }

  // getter for current patient
  Map<String, dynamic>? get patient => _currentPatient;

  // --- AUTHENTICATION METHODS ---

  Future<Map<String, dynamic>> login(String identifier, String password) async {
    try {
      final response = await _dio.post(
        '/patients/login',
        data: {'phoneNumber': identifier, 'password': password},
      );

      // CRITICAL: Capture the token from the body
      if (response.data['token'] != null) {
        _authToken = response.data['token'];
        print("Token captured: $_authToken"); // Debug print
      }

      // CRITICAL: Capture the patient object
      // Adjust key 'data' -> 'patient' based on your backend response structure
      // Backend sends: { token: "...", data: { patient: { ... } } } or similar
      if (response.data['data'] != null &&
          response.data['data']['patient'] != null) {
        _currentPatient = response.data['data']['patient'];
      } else if (response.data['patient'] != null) {
        _currentPatient = response.data['patient'];
      }

      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _dio.get('/patients/logout');
      await _cookieJar.deleteAll();
      _authToken = null; // Clear token
      _currentPatient = null; // Clear patient data
    } catch (e) {
      // Ignore errors
    }
  }

  Future<Map<String, dynamic>> getProfile() async {
    try {
      // Assumed endpoint based on backend controller 'getMyProfile' using req.user
      final response = await _dio.get('/patients/me');

      // Backend returns: { "patient": { ... } }
      if (response.data['patient'] != null) {
        _currentPatient = response.data['patient']; // Update local cache
        return response.data['patient'];
      } else {
        throw Exception("Profile data not found in response");
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }
  // --- PRESCRIPTION METHODS ---

  Future<List<dynamic>> getPrescriptions() async {
    try {
      // Note: Ensure your backend route is exactly this
      final response = await _dio.get('/prescriptions/my');

      if (response.statusCode == 200) {
        // Handle nested data structure safely
        final data = response.data;
        if (data['data'] != null && data['data']['prescriptions'] != null) {
          return data['data']['prescriptions'];
        } else if (data['prescriptions'] != null) {
          return data['prescriptions'];
        }
        return [];
      } else {
        throw Exception('Failed to load prescriptions');
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<dynamic> getPrescriptionDetails(String id) async {
    try {
      final response = await _dio.get('/prescriptions/$id');
      return response.data['data']['prescription'];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // --- LAB REPORT METHODS ---

  Future<List<dynamic>> getLabReports() async {
    try {
      // Use the ID from the logged-in patient
      // print(_currentPatient);
      if (_currentPatient == null || _currentPatient!['_id'] == null) {
        throw Exception("Patient not logged in or ID missing");
      }

      final patientId = _currentPatient!['_id']; // Assuming mongo uses _id

      final response = await _dio.get('/reports/patient/$patientId');

      // Handle response structure (adjust based on backend)
      // e.g. { status: "success", data: { reports: [...] } } or { reports: [...] }
      final data = response.data;
      if (data['reports'] != null) {
        return data['reports'];
      } else if (data['data'] != null && data['data']['reports'] != null) {
        return data['data']['reports'];
      }

      return [];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  String _handleError(DioException e) {
    if (e.response != null) {
      return e.response?.data['msg'] ??
          e.response?.data['error'] ??
          'Server Error: ${e.response?.statusCode}';
    } else {
      return 'Connection Error. Check your internet or server IP.';
    }
  }
}
