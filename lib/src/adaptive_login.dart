import 'dart:async';
import 'dart:io' show Platform;

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart'; 
import 'package:googleapis_auth/auth_io.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/link.dart';

import 'app_state.dart';


typedef _AdaptiveLoginButtonWidget = Widget Function({
  required VoidCallback? onPressed,
});

class AdaptiveLogin extends StatelessWidget {
  const AdaptiveLogin({
    super.key,
    required this.clientId,
    required this.scopes,
    required this.loginButtonChild,
  });

  final ClientId clientId;
  final List<String> scopes;
  final Widget loginButtonChild;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || Platform.isAndroid || Platform.isIOS) {
      return _GoogleSignInLogin(
        button: _loginButton,
        scopes: scopes,
      );
    } else {
      return _GoogleApisAuthLogin(
        button: _loginButton,
        scopes: scopes,
        clientId: clientId,
      );
    }
  }

  Widget _loginButton({required VoidCallback? onPressed}) => ElevatedButton(
        onPressed: onPressed,
        child: loginButtonChild,
      );
}

// --- VERSIÓN CORREGIDA PARA WEB Y MÓVIL ---

class _GoogleSignInLogin extends StatefulWidget {
  const _GoogleSignInLogin({
    required this.button,
    required this.scopes,
  });

  final _AdaptiveLoginButtonWidget button;
  final List<String> scopes;

  @override
  State<_GoogleSignInLogin> createState() => _GoogleSignInLoginState();
}

class _GoogleSignInLoginState extends State<_GoogleSignInLogin> {
  GoogleSignIn? _googleSignIn;
  StreamSubscription? _subscription;
  bool _isLoading = false; // Para mostrar un indicador de carga

  @override
  void initState() {
    super.initState();
    _googleSignIn = GoogleSignIn(scopes: widget.scopes);

    // El listener ahora llama a una función async para manejar el login
    _subscription = _googleSignIn!.onCurrentUserChanged.listen((account) {
      if (account != null) {
        _handleSignIn(account);
      }
    });

    // Intenta iniciar sesión en silencio al cargar la app
    _googleSignIn!.signInSilently();
  }

  // Función dedicada para manejar el inicio de sesión con async/await
  Future<void> _handleSignIn(GoogleSignInAccount account) async {
    setState(() => _isLoading = true);
    try {
      final authClient = await _googleSignIn!.authenticatedClient();
      if (!mounted) return;

      if (authClient != null) {
        context.read<AuthedUserPlaylists>().authClient = authClient;
        context.go('/');
      } else {
        setState(() => _isLoading = false);
      }
    } catch (error) {
      print('Error al obtener el cliente autenticado: $error');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ***** LA CORRECCIÓN ESTÁ AQUÍ *****
  Future<void> _doManualSignIn() async {
    // ESTA LÍNEA FUERZA EL CIERRE DE SESIÓN PARA OBTENER UN TOKEN NUEVO
    await _googleSignIn?.signOut();

    setState(() => _isLoading = true);
    try {
      await _googleSignIn!.signIn();
      // El listener onCurrentUserChanged se encargará del resto
    } catch (error) {
      print('El usuario canceló o hubo un error en el inicio de sesión: $error');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _isLoading
            ? const CircularProgressIndicator()
            : widget.button(onPressed: _doManualSignIn),
      ),
    );
  }
}

// --- VERSIÓN CORREGIDA PARA ESCRITORIO ---

class _GoogleApisAuthLogin extends StatefulWidget {
  const _GoogleApisAuthLogin({
    required this.button,
    required this.scopes,
    required this.clientId,
  });

  final _AdaptiveLoginButtonWidget button;
  final List<String> scopes;
  final ClientId clientId;

  @override
  State<_GoogleApisAuthLogin> createState() => _GoogleApisAuthLoginState();
}

class _GoogleApisAuthLoginState extends State<_GoogleApisAuthLogin> {
  Uri? _authUrl;

  @override
  void initState() {
    super.initState();
    _startDesktopLogin();
  }

  Future<void> _startDesktopLogin() async {
    try {
      final authClient = await clientViaUserConsent(
        widget.clientId,
        widget.scopes,
        (url) {
          if (mounted) setState(() => _authUrl = Uri.parse(url));
        },
      );
      if (!mounted) return;
      context.read<AuthedUserPlaylists>().authClient = authClient;
      context.go('/');
    } catch (e) {
      print('Error en el login de escritorio (probablemente el usuario cerró la ventana): $e');
      // Aquí podrías mostrar un mensaje de error al usuario
      if (mounted) {
        // Opcional: podrías querer cerrar la app o mostrar un botón de reintento
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authUrl = _authUrl;
    // Muestra el botón para abrir el navegador solo cuando la URL está lista
    return Scaffold(
      body: Center(
        child: authUrl != null
            ? Link(
                uri: authUrl,
                builder: (context, followLink) =>
                    widget.button(onPressed: followLink),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}