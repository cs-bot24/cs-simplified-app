// Study Groups: full-screen photo viewer (pinch to zoom).

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

void openGroupImage(BuildContext context, String url, String caption) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => GroupImageViewer(url: url, caption: caption)),
  );
}

class GroupImageViewer extends StatelessWidget {
  final String url;
  final String caption;
  const GroupImageViewer({super.key, required this.url, this.caption = ''});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                  placeholder: (_, __) =>
                      const Center(child: CircularProgressIndicator()),
                  errorWidget: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 48),
                ),
              ),
            ),
          ),
          if (caption.isNotEmpty)
            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                color: Colors.black87,
                padding: const EdgeInsets.all(14),
                child: Text(caption,
                    style: const TextStyle(color: Colors.white, fontSize: 15)),
              ),
            ),
        ],
      ),
    );
  }
}
