import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bmc_audio_flutter/bmc_audio_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BMC Audio Demo',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const AudioPage(),
    );
  }
}

// ─── Model ────────────────────────────────────────────────────────────────────

class _Track {
  _Track(this.path) : name = path.split(Platform.pathSeparator).last;

  final String path;
  final String name;
  int delayMs = 0;
  final TextEditingController delayController = TextEditingController(
    text: '0',
  );

  void dispose() => delayController.dispose();
}

// ─── Page ─────────────────────────────────────────────────────────────────────

class AudioPage extends StatefulWidget {
  const AudioPage({super.key});

  @override
  State<AudioPage> createState() => _AudioPageState();
}

class _AudioPageState extends State<AudioPage> {
  static const int _sampleRate = 16000;
  static const int _chunkSize = 1280; // bytes per push

  final BmcAudio _audio = BmcAudio();
  final List<_Track> _tracks = [];

  bool _mixerStarted = false;
  bool _isPlaying = false;
  bool _useSpeaker = false;
  bool _stopRequested = false;
  int _selectedDeviceIndex = 0;
  Map<int, int> trackIndexToStreamId = {};

  // Delay giữa các chunk (ms) – người dùng có thể chỉnh
  int _delayMs = 1;
  final TextEditingController _delayController = TextEditingController(
    text: '1',
  );

  // ── Mixer lifecycle ──────────────────────────────────────────────────────

  void _ensureMixer() {
    if (_mixerStarted) return;
    if (_audio.startMixer(_sampleRate) == 0) _mixerStarted = true;
  }

  void _destroyAllStreams() {
    for (final streamId in trackIndexToStreamId.values) {
      _audio.destroyStream(streamId);
    }
    trackIndexToStreamId.clear();
  }

  void _stopAudioEngine() {
    _stopRequested = true;
    _destroyAllStreams();
    if (_mixerStarted) {
      _audio.stopMixer();
      _mixerStarted = false;
    }
  }

  @override
  void dispose() {
    _stopAudioEngine();
    _delayController.dispose();
    for (final t in _tracks) t.dispose();
    super.dispose();
  }

  Future<void> onToggleSpeaker(bool useSpeaker) async {
    if (useSpeaker) {
      await BmcAudioFlutter.useSpeaker();
    } else {
      await BmcAudioFlutter.useEarpiece();
    }
    setState(() => _useSpeaker = useSpeaker);
  }

  Future<void> _showDevicePicker() async {
    _ensureMixer();
    final count = _audio.getPlaybackDeviceCount();
    if (count <= 0) return;
    final devices = List.generate(
      count,
      (i) => _audio.getPlaybackDeviceName(i),
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setLocal) => SimpleDialog(
                  title: const Text('Chọn thiết bị phát'),
                  children: [
                    for (int i = 0; i < devices.length; i++)
                      SimpleDialogOption(
                        onPressed: () {
                          _audio.switchPlaybackDevice(i);
                          setState(() => _selectedDeviceIndex = i);
                          Navigator.pop(ctx);
                        },
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              child:
                                  i == _selectedDeviceIndex
                                      ? const Icon(Icons.check, size: 18)
                                      : null,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(devices[i])),
                          ],
                        ),
                      ),
                  ],
                ),
          ),
    );
  }

  // ── File list management ─────────────────────────────────────────────────

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.any,
      withData: false,
    );
    if (result == null) return;
    setState(() {
      for (final pf in result.files) {
        if (pf.path != null) _tracks.add(_Track(pf.path!));
      }
    });
  }

  void _removeTrack(int index) {
    if (_isPlaying) return;
    _tracks[index].dispose();
    setState(() => _tracks.removeAt(index));
  }

  void _clearAll() {
    if (_isPlaying) return;
    for (final t in _tracks) t.dispose();
    setState(() => _tracks.clear());
  }

  // ── Playback ─────────────────────────────────────────────────────────────

  /// Đẩy toàn bộ dữ liệu của [track] vào native stream [streamId], sau delay khởi đầu.
  Future<void> _streamFile(int streamId, _Track track) async {
    if (track.delayMs > 0)
      await Future.delayed(Duration(milliseconds: track.delayMs));
    final raf = await File(track.path).open();
    try {
      while (true) {
        if (_stopRequested) break;
        final chunk = await raf.read(_chunkSize);
        if (chunk.isEmpty) break;
        if (_stopRequested) break;
        _audio.pushPcmS16Mono(streamId, Uint8List.fromList(chunk));
        if (_delayMs > 0)
          await Future.delayed(Duration(milliseconds: _delayMs));
      }
    } finally {
      await raf.close();
    }
    if (!_stopRequested) {
      _audio.endStream(streamId);
    }
  }

  Future<void> _stopAll() async {
    if (!_isPlaying && !_mixerStarted) return;
    _stopAudioEngine();
    if (mounted) {
      setState(() => _isPlaying = false);
    }
  }

  Future<void> _playAll() async {
    if (_tracks.isEmpty || _isPlaying) return;
    _ensureMixer();
    _stopRequested = false;
    trackIndexToStreamId.clear();

    setState(() => _isPlaying = true);

    await onToggleSpeaker(
      _useSpeaker,
    ); // Cập nhật lại thiết bị phát nếu người dùng đã toggle trước đó
    // Tạo stream cho từng track

    for (int i = 0; i < _tracks.length; i++) {
      final streamId = _audio.createStream();
      if (streamId >= 0) trackIndexToStreamId[i] = streamId;
    }

    // Phát đồng thời tất cả
    try {
      await Future.wait([
        for (final entry in trackIndexToStreamId.entries)
          _streamFile(entry.value, _tracks[entry.key]),
      ]);
      await _audio.waitMixerIdleAsync();
    } finally {
      _destroyAllStreams();
      if (mounted) {
        setState(() => _isPlaying = false);
      }
    }
  }

  // ── UI ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BMC Audio – PCM Player'),
        actions: [
          if (Platform.isAndroid || Platform.isIOS)
            IconButton(
              tooltip:
                  _useSpeaker ? 'Đang dùng loa ngoài' : 'Đang dùng loa trong',
              icon: Icon(_useSpeaker ? Icons.volume_up : Icons.hearing),
              onPressed: () => onToggleSpeaker(!_useSpeaker),
            )
          else if (Platform.isWindows)
            IconButton(
              tooltip: 'Chọn thiết bị phát',
              icon: const Icon(Icons.speaker),
              onPressed: _showDevicePicker,
            ),

          if (_tracks.isNotEmpty && !_isPlaying)
            IconButton(
              tooltip: 'Xoá tất cả',
              icon: const Icon(Icons.delete_sweep),
              onPressed: _clearAll,
            ),
        ],
      ),
      body: Column(
        children: [
          // ── Delay control ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                const Text('Delay (ms):'),
                const SizedBox(width: 12),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _delayController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                    ),
                    onChanged: (v) => _delayMs = int.tryParse(v) ?? _delayMs,
                    enabled: !_isPlaying,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  '≈ ${_chunkSize ~/ 2} samples / chunk',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),

          const Divider(),

          // ── Track list ─────────────────────────────────────────────────
          Expanded(
            child:
                _tracks.isEmpty
                    ? const Center(
                      child: Text('Chưa có tệp. Nhấn + để thêm tệp PCM.'),
                    )
                    : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _tracks.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder:
                          (context, i) => _TrackTile(
                            index: i + 1,
                            track: _tracks[i],
                            canRemove: !_isPlaying,
                            onRemove: () => _removeTrack(i),
                            onDelayChanged: (v) => _tracks[i].delayMs = v,
                          ),
                    ),
          ),

          // ── Bottom bar ─────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _isPlaying ? null : _pickFiles,
                      icon: const Icon(Icons.add),
                      label: const Text('Thêm tệp PCM'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed:
                          _isPlaying
                              ? _stopAll
                              : (_tracks.isNotEmpty ? _playAll : null),
                      style:
                          _isPlaying
                              ? FilledButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                              )
                              : null,
                      icon:
                          _isPlaying
                              ? const Icon(Icons.stop)
                              : const Icon(Icons.play_arrow),
                      label: Text(_isPlaying ? 'Dừng phát' : 'Phát tất cả'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Track tile ───────────────────────────────────────────────────────────────

class _TrackTile extends StatelessWidget {
  const _TrackTile({
    required this.index,
    required this.track,
    required this.canRemove,
    required this.onRemove,
    required this.onDelayChanged,
  });

  final int index;
  final _Track track;
  final bool canRemove;
  final VoidCallback onRemove;
  final ValueChanged<int> onDelayChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            CircleAvatar(radius: 16, child: Text('$index')),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.name,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    track.path,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 72,
              child: TextField(
                controller: track.delayController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                enabled: canRemove,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  suffixText: 'ms',
                  labelText: 'Delay',
                ),
                onChanged: (v) => onDelayChanged(int.tryParse(v) ?? 0),
              ),
            ),
            IconButton(
              tooltip: 'Xoá',
              icon: const Icon(Icons.close),
              onPressed: canRemove ? onRemove : null,
            ),
          ],
        ),
      ),
    );
  }
}
