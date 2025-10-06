// lib/src/adaptive_image.dart - CÓDIGO FINAL Y SIMPLE

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

class AdaptiveImage extends StatelessWidget {
  final String _url;

  AdaptiveImage.network(String url, {super.key}) 
      : _url = url;

  AdaptiveImage.networkAdaptable(String url, {super.key})
      : _url = kIsWeb
            ? (Uri.parse(url) 
                .replace(host: 'localhost', port: 8080, scheme: 'http') 
                .toString()) 
            : url;

  const AdaptiveImage({super.key}) : _url = ''; 

  @override
  Widget build(BuildContext context) {
    return Image.network(_url); 
  }
}