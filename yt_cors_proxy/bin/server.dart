import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_cors_headers/shelf_cors_headers.dart';
import 'package:shelf_router/shelf_router.dart';

// Configura el router
final _router = Router()
  ..get('/', _rootHandler)
  ..get('/echo/<message>', _echoHandler)
  // Ruta para las miniaturas de YouTube
  ..get('/v/<videoId>/hqdefault.jpg', _thumbnailHandler); 

// Handler para la ruta raíz '/'
Response _rootHandler(Request req) {
  return Response.ok('Hello, World!\n');
}

// Handler para la ruta '/echo/<message>'
Response _echoHandler(Request request, String message) {
  return Response.ok('$message\n');
}

// Handler para cargar la miniatura de YouTube (Versión Corregida y Robusta)
Future<Response> _thumbnailHandler(Request request, String videoId) async {
  // Construye la URL de la miniatura de YouTube
  final youtubeUrl = 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';

  try {
    // 1. Hace la solicitud a YouTube
    final response = await http.get(Uri.parse(youtubeUrl));

    if (response.statusCode == 200) {
      // Obtiene el tipo de contenido que YouTube realmente devolvió
      final contentType = response.headers['content-type'] ?? '';

      // 2. Verifica que el contenido sea una imagen JPEG.
      // Si el ID es inválido, YouTube podría devolver text/html o un JPEG de error.
      if (contentType.contains('image/jpeg')) {
        // Devuelve los bytes de la imagen a Flutter
        return Response.ok(
          response.bodyBytes,
          headers: {
            'Content-Type': contentType, // Usa el Content-Type real
            'Cache-Control': 'public, max-age=86400',
          },
        );
      } else {
        // Si no es un JPEG, loguea el error y devuelve un 404 limpio
        print('Error: YouTube devolvió tipo de contenido $contentType (no-imagen) para el ID $videoId');
        return Response.notFound('YouTube thumbnail returned non-image data.');
      }
    } else {
      // Si YouTube no devuelve un 200 (ej: 404), informa un Not Found
      return Response.notFound('YouTube thumbnail not found for ID: $videoId. Status: ${response.statusCode}');
    }
  } catch (e) {
    print('Error fetching thumbnail: $e');
    return Response.internalServerError(body: 'Failed to fetch thumbnail.');
  }
}

void main(List<String> args) async {
  final ip = InternetAddress.anyIPv4;

  final handler = const Pipeline()
      .addMiddleware(corsHeaders())
      .addMiddleware(logRequests())
      .addHandler(_router); 

  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final server = await io.serve(handler, ip, port);
  print('Server listening on port ${server.port}');
}