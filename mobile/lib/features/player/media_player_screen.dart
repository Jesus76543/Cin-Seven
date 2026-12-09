import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../models/media_item.dart';
import '../../services/playback_service.dart';
import '../../state/app_state.dart';
import '../../widgets/cinema_loader.dart';

enum PlayerMode { viduki, trailer, cloudflareHls }

class MediaPlayerScreen extends StatefulWidget {
  final MediaItem media;
  final EpisodeItem? episode;
  final String? trailerKey;
  final bool preferCloudflareStream;

  const MediaPlayerScreen({
    super.key,
    required this.media,
    this.episode,
    this.trailerKey,
    this.preferCloudflareStream = false,
  });

  @override
  State<MediaPlayerScreen> createState() => _MediaPlayerScreenState();
}

class _MediaPlayerScreenState extends State<MediaPlayerScreen> {
  int _apiVersion = 2;
  PlayerMode _mode = PlayerMode.viduki;

  WebViewController? _webController;
  VideoPlayerController? _videoController;
  Timer? _progressTimer;
  PlaybackService? _playbackService;

  bool _loadingHls = false;
  String _hlsError = '';
  bool _controlsVisible = true;

  bool get _supportsEmbeddedWebView =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  String get _playerTitle {
    if (widget.trailerKey != null) {
      return 'Tráiler · ${widget.media.displayTitle}';
    }
    if (widget.episode != null) {
      final ep = widget.episode!;
      return '${widget.media.displayTitle} · T${ep.seasonNumber} E${ep.episodeNumber}: ${ep.name}';
    }
    return widget.media.displayTitle;
  }

  String get _sourceSubtitle {
    if (_mode == PlayerMode.trailer) return 'YouTube · Tráiler oficial';
    if (_mode == PlayerMode.cloudflareHls) return 'Cloudflare Stream · HLS';
    return switch (_apiVersion) {
      1 => 'Viduki · Multi Server',
      2 => 'Viduki · Multi Language',
      _ => 'Viduki · Multi Embeds',
    };
  }

  String get _currentEmbedUrl {
    if (widget.trailerKey != null) {
      return 'https://www.youtube-nocookie.com/embed/${widget.trailerKey}?autoplay=1&rel=0';
    }
    if (widget.episode != null) {
      final ep = widget.episode!;
      return 'https://www.viduki.net/$_apiVersion/tv/${widget.media.id}/${ep.seasonNumber}/${ep.episodeNumber}?color=f2384f';
    }
    return 'https://www.viduki.net/$_apiVersion/movie/${widget.media.id}?color=f2384f';
  }

  @override
  void initState() {
    super.initState();
    if (widget.trailerKey != null) {
      _mode = PlayerMode.trailer;
      _initWebView(_currentEmbedUrl);
    } else if (widget.preferCloudflareStream && !widget.media.isTv) {
      _mode = PlayerMode.cloudflareHls;
      _initCloudflareStream();
    } else {
      _mode = PlayerMode.viduki;
      _initWebView(_currentEmbedUrl);
    }
  }

  void _initWebView(String url) {
    if (!_supportsEmbeddedWebView) return;
    _webController ??= WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000));
    _webController!.loadRequest(Uri.parse(url));
  }

  Future<void> _initCloudflareStream() async {
    setState(() {
      _loadingHls = true;
      _hlsError = '';
    });
    final appState = context.read<AppState>();
    _playbackService = PlaybackService(appState.apiClient);
    try {
      final session = await _playbackService!.createSession(widget.media.id);
      final progress = await _playbackService!.getProgress(widget.media.id);
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(session.manifestUrl),
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      if (progress.positionSeconds > 5 &&
          progress.positionSeconds < controller.value.duration.inSeconds - 10) {
        await controller.seekTo(Duration(seconds: progress.positionSeconds));
      }
      await controller.play();
      _videoController = controller;
      _progressTimer = Timer.periodic(
        const Duration(seconds: 10),
        (_) => _saveCurrentProgress(),
      );
      setState(() => _loadingHls = false);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loadingHls = false;
        _hlsError = err.toString();
      });
    }
  }

  Future<void> _saveCurrentProgress() async {
    final vc = _videoController;
    final service = _playbackService;
    if (vc == null || service == null || !vc.value.isInitialized) return;
    final pos = vc.value.position.inSeconds;
    final dur = vc.value.duration.inSeconds;
    if (dur <= 0) return;
    try {
      await service.saveProgress(
        widget.media.id,
        positionSeconds: pos.clamp(0, dur),
        durationSeconds: dur,
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _saveCurrentProgress();
    _videoController?.dispose();
    super.dispose();
  }

  void _switchVidukiSource(int version) {
    setState(() {
      _mode = PlayerMode.viduki;
      _apiVersion = version;
    });
    _initWebView(_currentEmbedUrl);
  }

  Future<void> _openExternal() async {
    final uri = Uri.parse(_currentEmbedUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: const Color(0xFF07080B),
        appBar: AppBar(
          backgroundColor: const Color(0xFF090A0E),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _playerTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                _sourceSubtitle,
                style: const TextStyle(
                  color: Color(0xFFAAA9AD),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          actions: [
            if (_mode != PlayerMode.cloudflareHls)
              IconButton(
                tooltip: 'Abrir aparte',
                icon: const Icon(Icons.open_in_new, size: 20),
                onPressed: _openExternal,
              ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: Container(
                color: Colors.black,
                alignment: Alignment.center,
                child: _mode == PlayerMode.cloudflareHls
                    ? _buildHlsPlayer()
                    : _buildWebViewOrFallback(),
              ),
            ),
            if (widget.trailerKey == null) _buildSourceFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHlsPlayer() {
    if (_loadingHls) {
      return const CinemaFilmReelLoader(
        size: 48,
        label: 'Preparando reproducción autorizada…',
      );
    }
    if (_hlsError.isNotEmpty || _videoController == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _hlsError.isNotEmpty
                  ? _hlsError
                  : 'No se pudo cargar el video HLS.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                setState(() => _mode = PlayerMode.viduki);
                _initWebView(_currentEmbedUrl);
              },
              style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
              child: const Text('Usar reproductor multi-fuente'),
            ),
          ],
        ),
      );
    }

    final vc = _videoController!;
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: vc,
      builder: (context, value, _) {
        return GestureDetector(
          onTap: () => setState(() => _controlsVisible = !_controlsVisible),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AspectRatio(
                aspectRatio:
                    value.aspectRatio > 0 ? value.aspectRatio : 16 / 9,
                child: VideoPlayer(vc),
              ),
              if (_controlsVisible)
                Positioned.fill(
                  child: Container(
                    color: Colors.black38,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          iconSize: 56,
                          color: Colors.white,
                          icon: Icon(
                            value.isPlaying
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_filled,
                          ),
                          onPressed: () {
                            if (value.isPlaying) {
                              vc.pause();
                              _saveCurrentProgress();
                            } else {
                              vc.play();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 8,
                child: VideoProgressIndicator(
                  vc,
                  allowScrubbing: true,
                  colors: const VideoProgressColors(
                    playedColor: AppColors.accent,
                    bufferedColor: Colors.white30,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWebViewOrFallback() {
    if (_supportsEmbeddedWebView && _webController != null) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: WebViewWidget(controller: _webController!),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.play_circle_outline,
            color: AppColors.accent,
            size: 56,
          ),
          const SizedBox(height: 14),
          Text(
            _playerTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'El reproductor integrado está disponible en Android e iOS. Puedes abrir la transmisión directamente desde el navegador.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _openExternal,
            icon: const Icon(Icons.open_in_new, size: 17),
            label: const Text('Abrir reproductor'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
          ),
        ],
      ),
    );
  }

  Widget _buildSourceFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      decoration: BoxDecoration(
        color: const Color(0xFF090A0E),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '¿No carga? Prueba otra fuente:',
            style: TextStyle(color: Color(0xFFAAA9AD), fontSize: 11),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final entry in const [
                (2, 'Multi idioma'),
                (1, 'Multi servidor'),
                (3, 'Más fuentes'),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: OutlinedButton(
                      onPressed: () => _switchVidukiSource(entry.$1),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        backgroundColor: _mode == PlayerMode.viduki &&
                                _apiVersion == entry.$1
                            ? AppColors.accent.withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.06),
                        side: BorderSide(
                          color: _mode == PlayerMode.viduki &&
                                  _apiVersion == entry.$1
                              ? AppColors.accent
                              : Colors.white.withValues(alpha: 0.18),
                        ),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(entry.$2),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
