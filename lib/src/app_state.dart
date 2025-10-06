import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:googleapis/youtube/v3.dart';
import 'package:http/http.dart' as http;

class AuthedUserPlaylists extends ChangeNotifier {
  set authClient(http.Client client) {
    _api = YouTubeApi(client);
    _loadPlaylists();
  }

  bool get isLoggedIn => _api != null;

  YouTubeApi? _api;

  final List<Playlist> _playlists = [];
  List<Playlist> get playlists => UnmodifiableListView(_playlists);

  final Map<String, List<PlaylistItem>> _playlistItems = {};
  List<PlaylistItem> playlistItems({required String playlistId}) {
    if (!_playlistItems.containsKey(playlistId)) {
      _playlistItems[playlistId] = [];
      _retrievePlaylist(playlistId);
    }
    return UnmodifiableListView(_playlistItems[playlistId]!);
  }

  Future<void> _loadPlaylists() async {
    if (_api == null) return;
    
    String? nextPageToken;
    _playlists.clear();

    do {
      final response = await _api!.playlists.list(
        ['snippet', 'contentDetails', 'id'],
        mine: true,
        maxResults: 50,
        pageToken: nextPageToken,
      );

      if (response.items != null) {
        _playlists.addAll(response.items!);
      }
      
      _playlists.sort((a, b) => a.snippet!.title!
          .toLowerCase()
          .compareTo(b.snippet!.title!.toLowerCase()));
      
      // ESTA ES LA LÍNEA QUE CORRIGE EL WARNING
      nextPageToken = response.nextPageToken; 
      
      notifyListeners();
    } while (nextPageToken != null);
  }

  Future<void> _retrievePlaylist(String playlistId) async {
    if (_api == null) return;

    String? nextPageToken;
    do {
      var response = await _api!.playlistItems.list(
        ['snippet', 'contentDetails'],
        playlistId: playlistId,
        maxResults: 25,
        pageToken: nextPageToken,
      );
      
      var items = response.items;
      if (items != null) {
        _playlistItems[playlistId]!.addAll(items);
      }
      
      notifyListeners();
      nextPageToken = response.nextPageToken;
    } while (nextPageToken != null);
  }
}