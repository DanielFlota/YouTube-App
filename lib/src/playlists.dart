import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:googleapis/youtube/v3.dart';
import 'package:provider/provider.dart';

import 'app_state.dart'; // Contains AuthedUserPlaylists and definitions

// Defining the callback function type
typedef PlaylistSelectedCallback = void Function(Playlist playlist);

class Playlists extends StatelessWidget {
  const Playlists({required this.playlistSelected, super.key});
  
  final PlaylistSelectedCallback playlistSelected;

  @override
  Widget build(BuildContext context) {
    // CORRECCIÓN CLAVE: Usar AuthedUserPlaylists en lugar del estado anterior
    return Consumer<AuthedUserPlaylists>(
      builder: (context, authedUser, child) {
        // If the user is not logged in, we show a prompt to log in
        if (!authedUser.isLoggedIn) {
          // Navigate to the login screen using GoRouter
          return Center(
            child: ElevatedButton(
              onPressed: () => context.go('/login'),
              child: const Text('Please log in to see your playlists'),
            ),
          );
        }

        final playlists = authedUser.playlists;

        // While the data is loading
        if (playlists.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        // Once the data is loaded
        return _PlaylistsListView(
          items: playlists,
          playlistSelected: playlistSelected,
        );
      },
    );
  }
}

// NOTE: We use the simpler version of the ListView for this file for consistency.
class _PlaylistsListView extends StatelessWidget {
  const _PlaylistsListView({required this.items, required this.playlistSelected});

  final List<Playlist> items;
  final PlaylistSelectedCallback playlistSelected; 

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(child: Text("No playlists found."));
    }
    
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        var playlist = items[index];
        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: ListTile(
            leading: Image.network(
              // NOTE: If this widget is called on Web, you might need AdaptiveImage.networkAdaptable here.
              playlist.snippet!.thumbnails!.default_!.url!,
            ),
            title: Text(playlist.snippet!.title!),
            subtitle: Text(
              playlist.snippet!.description!,
            ),
            onTap: () {
              // Calls the callback function
              playlistSelected(playlist); 
            },
          ),
        );
      },
    );
  }
}