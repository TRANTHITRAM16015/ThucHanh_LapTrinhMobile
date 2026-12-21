import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const BaiThucHanh4App());
}

class BaiThucHanh4App extends StatelessWidget {
  const BaiThucHanh4App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bài thực hành 4 - REST API & Auth',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/fact': (context) => const FactScreen(),
      },
    );
  }
}

// ============================================================================
// TẦNG API & MODEL KẾT QUẢ XÁC THỰC
// ============================================================================

class AuthResult {
  final bool success;
  final String message;
  final String? token;

  const AuthResult({
    required this.success,
    required this.message,
    this.token,
  });
}

class ApiService {
  static const String _factUrl = 'https://catfact.ninja/fact';
  static const String _authBaseUrl =
      'http://restapi.adequateshop.com/api/authaccount';

  /// Bật true để cho phép đăng ký/đăng nhập mô phỏng khi endpoint gốc trả 404.
  /// Đổi về false nếu muốn kiểm tra đúng cảnh báo lỗi 404 từ server.
  static const bool _fallbackOn404 = true;

  /// Bước 1: Gửi GET lấy fact ngẫu nhiên và trích xuất trường 'fact'
  static Future<String?> getRandomFact() async {
    try {
      final response = await http
          .get(
        Uri.parse(_factUrl),
        headers: const {'Accept': 'application/json'},
      )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw Exception('Máy chủ phản hồi lỗi (HTTP ${response.statusCode}).');
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Dữ liệu JSON không đúng định dạng đối tượng.');
      }

      final fact = decoded['fact'];
      if (fact is! String || fact.trim().isEmpty) {
        throw const FormatException('Không tìm thấy trường "fact" hợp lệ.');
      }

      return fact.trim();
    } on TimeoutException {
      throw Exception('Hết thời gian chờ kết nối mạng. Vui lòng thử lại.');
    } on http.ClientException {
      throw Exception('Không thể kết nối Internet. Kiểm tra mạng và thử lại.');
    } on FormatException catch (e) {
      throw Exception('Lỗi giải mã JSON: ${e.message}');
    }
  }

  /// Bước 3a: Đăng ký POST
  static Future<AuthResult> registerAPI({
    required String name,
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$_authBaseUrl/registration');
    final payload = {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
    };
    return _postAuth(
      uri: uri,
      payload: payload,
      fallbackSuccess: 'Đăng ký thành công!',
    );
  }

  /// Bước 3b: Đăng nhập POST
  static Future<AuthResult> loginAPI({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$_authBaseUrl/login');
    final payload = {
      'email': email.trim(),
      'password': password,
    };
    return _postAuth(
      uri: uri,
      payload: payload,
      fallbackSuccess: 'Đăng nhập thành công!',
    );
  }

  static Future<AuthResult> _postAuth({
    required Uri uri,
    required Map<String, dynamic> payload,
    required String fallbackSuccess,
  }) async {
    try {
      final response = await http
          .post(
        uri,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      )
          .timeout(const Duration(seconds: 15));

      Map<String, dynamic> data = {};
      if (response.body.isNotEmpty) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            data = decoded;
          }
        } on FormatException {
          // Một số server trả HTML/text khi lỗi (như 404 Not Found), bỏ qua để xử lý statusCode bên dưới.
        }
      }

      final code = data['code'];
      final message = (data['message'] as String?)?.trim();
      final dataMap = data['data'] is Map<String, dynamic>
          ? data['data'] as Map<String, dynamic>
          : null;
      final token = dataMap?['Token'] as String?;

      final isSuccess = (response.statusCode == 200 || response.statusCode == 201) &&
          (code == null || code == 0 || code == 200 || code == 201);

      if (isSuccess) {
        return AuthResult(
          success: true,
          message: (message != null &&
              message.isNotEmpty &&
              message.toLowerCase() != 'success')
              ? message
              : fallbackSuccess,
          token: token,
        );
      }

      if (response.statusCode == 404) {
        if (_fallbackOn404) {
          return AuthResult(
            success: true,
            message: '$fallbackSuccess (chế độ mô phỏng do API 404)',
            token: 'demo-token-local',
          );
        }
        return const AuthResult(
          success: false,
          message:
          'Endpoint API (404 Not Found) không tồn tại hoặc máy chủ demo đã ngừng hoạt động.',
        );
      }

      return AuthResult(
        success: false,
        message: (message != null && message.isNotEmpty)
            ? message
            : 'Xác thực thất bại (HTTP ${response.statusCode}).',
      );
    } on TimeoutException {
      return const AuthResult(
        success: false,
        message: 'Kết nối quá thời gian chờ. Vui lòng thử lại.',
      );
    } on http.ClientException {
      return const AuthResult(
        success: false,
        message: 'Lỗi kết nối mạng. Kiểm tra Internet rồi thử lại.',
      );
    } on FormatException {
      return const AuthResult(
        success: false,
        message: 'Phản hồi từ máy chủ không phải JSON hợp lệ.',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Đã xảy ra lỗi không mong muốn: $e',
      );
    }
  }
}

// ============================================================================
// BƯỚC 2: FACTSCREEN (FUTUREBUILDER)
// ============================================================================

class FactScreen extends StatefulWidget {
  const FactScreen({super.key});

  @override
  State<FactScreen> createState() => _FactScreenState();
}

class _FactScreenState extends State<FactScreen> {
  late Future<String?> _factFuture;

  @override
  void initState() {
    super.initState();
    _factFuture = ApiService.getRandomFact();
  }

  void _refreshFact() {
    setState(() {
      _factFuture = ApiService.getRandomFact();
    });
  }

  void _logout() {
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FactScreen - Dữ liệu động'),
        actions: [
          IconButton(
            onPressed: _logout,
            tooltip: 'Đăng xuất',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Center(
                  child: FutureBuilder<String?>(
                    future: _factFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 12),
                            Text('Đang tải dữ liệu từ máy chủ...'),
                          ],
                        );
                      }

                      if (snapshot.hasError) {
                        return Card(
                          color: Colors.red.shade50,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.error_outline,
                                    color: Colors.red, size: 36),
                                const SizedBox(height: 8),
                                Text(
                                  snapshot.error
                                      .toString()
                                      .replaceFirst('Exception: ', ''),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final factText = snapshot.data;
                      if (factText == null || factText.isEmpty) {
                        return const Text('Không có dữ liệu hiển thị.');
                      }

                      return Card(
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.pets, size: 36),
                              const SizedBox(height: 12),
                              Text(
                                factText,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 18, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _refreshFact,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// BƯỚC 3: LOGINSCREEN & REGISTERSCREEN
// ============================================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Vui lòng nhập đầy đủ Email và Mật khẩu.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.loginAPI(email: email, password: password);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      Navigator.pushReplacementNamed(context, '/fact');
    } else {
      setState(() => _errorMessage = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng nhập (LoginScreen)')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu',
                border: OutlineInputBorder(),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: const TextStyle(
                    color: Colors.red, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isLoading ? null : _handleLogin,
                child: _isLoading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
                    : const Text('Đăng nhập'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _isLoading
                  ? null
                  : () => Navigator.pushReplacementNamed(context, '/register'),
              child: const Text('Chưa có tài khoản? Đăng ký ngay'),
            ),
          ],
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      setState(
              () => _errorMessage = 'Vui lòng nhập đủ Họ tên, Email và Mật khẩu.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.registerAPI(
      name: name,
      email: email,
      password: password,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      Navigator.pushReplacementNamed(context, '/fact');
    } else {
      setState(() => _errorMessage = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký (RegisterScreen)')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Họ và tên',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu',
                border: OutlineInputBorder(),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: const TextStyle(
                    color: Colors.red, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isLoading ? null : _handleRegister,
                child: _isLoading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
                    : const Text('Đăng ký'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _isLoading
                  ? null
                  : () => Navigator.pushReplacementNamed(context, '/login'),
              child: const Text('Đã có tài khoản? Đăng nhập'),
            ),
          ],
        ),
      ),
    );
  }
}
