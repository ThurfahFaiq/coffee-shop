import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.sessionCheck});

  final Future<http.Response> Function()? sessionCheck;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _isLoading = true;
  bool _isAuthenticated = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await ApiService.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final response =
          await (widget.sessionCheck?.call() ?? ApiService.get('/auth/me'));
      if (!mounted) return;

      if (response.statusCode == 401) {
        await ApiService.logout();
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      if (response.statusCode != 200) {
        setState(() {
          _errorMessage =
              'Sesi belum dapat diperiksa (HTTP ${response.statusCode}).';
          _isLoading = false;
        });
        return;
      }

      final body = jsonDecode(response.body);
      final data = body is Map<String, dynamic> ? body['data'] : null;
      final role = data is Map<String, dynamic> ? data['role'] : null;
      final name = data is Map<String, dynamic> ? data['name'] : null;
      final email = data is Map<String, dynamic> ? data['email'] : null;
      if ((role != 'admin' && role != 'customer') ||
          name is! String ||
          email is! String) {
        setState(() {
          _errorMessage = 'Data sesi dari server tidak valid.';
          _isLoading = false;
        });
        return;
      }

      await ApiService.saveRole(role as String);
      await ApiService.saveProfile(name: name, email: email);
      if (mounted) {
        setState(() {
          _isAuthenticated = true;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Tidak dapat memeriksa sesi: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _signOut() async {
    await ApiService.logout();
    if (!mounted) return;
    setState(() {
      _isAuthenticated = false;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: CafeColors.coffee),
        ),
      );
    }

    if (_isAuthenticated) return const HomeScreen();
    if (_errorMessage == null) return const LoginScreen();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 48,
                  color: CafeColors.coffee,
                ),
                const SizedBox(height: 14),
                Text(_errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _restoreSession,
                  child: const Text('Coba lagi'),
                ),
                TextButton(
                  onPressed: _signOut,
                  child: const Text('Kembali ke login'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
