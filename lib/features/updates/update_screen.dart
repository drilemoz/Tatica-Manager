import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/widgets/common.dart';
import '../../core/config/app_info.dart';
import 'update_manifest.dart';

class UpdateScreen extends StatefulWidget {
  const UpdateScreen({super.key});

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {
  static const _native = MethodChannel('tatica_manager/updates');
  static const _repository = String.fromEnvironment('UPDATE_REPOSITORY',
      defaultValue: 'adriedsonlemoz/Tatica-Manager');
  HttpClient? _client;
  UpdateManifest? _release;
  UpdateAsset? _asset;
  Directory? _directory;
  File? _file;
  int _installed = 0;
  int _received = 0;
  double _speed = 0;
  String _architecture = '—';
  String _status = 'Consultando…';
  bool _busy = false;
  bool _downloading = false;
  bool _paused = false;
  bool _ready = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_check());
  }

  void _refresh(VoidCallback callback) {
    if (mounted && !_disposed) setState(callback);
  }

  HttpClient _newClient() {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    _client = client;
    return client;
  }

  Uri _url(String path) => Uri.https('github.com', '/$_repository/releases/$path');

  Future<HttpClientResponse> _get(HttpClient client, Uri url, {int start = 0}) async {
    final request = await client.getUrl(url).timeout(const Duration(seconds: 30));
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
    if (start > 0) request.headers.set(HttpHeaders.rangeHeader, 'bytes=$start-');
    return request.close().timeout(const Duration(seconds: 30));
  }

  Future<void> _check() async {
    if (_busy) return;
    _refresh(() {
      _busy = true;
      _ready = false;
      _release = null;
      _asset = null;
      _file = null;
      _received = 0;
      _status = 'Consultando GitHub Releases…';
    });
    final client = _newClient();
    try {
      if (!Platform.isAndroid) throw UnsupportedError('Atualizações disponíveis apenas no Android.');
      final device = await _native.invokeMapMethod<String, dynamic>('info');
      if (device == null) throw StateError('Informações do dispositivo indisponíveis.');
      final abis = List<String>.from(device['abis'] as List);
      _installed = device['versionCode'] as int;
      _architecture = abis.isEmpty ? 'Desconhecida' : abis.first;
      _directory = Directory(device['directory'] as String);
      final response = await _get(client, _url('latest/download/update.json'));
      if (response.statusCode == 404) throw StateError('Ainda não há release oficial com atualização disponível.');
      if (response.statusCode != 200) throw HttpException('GitHub HTTP ${response.statusCode}');
      final data = <int>[];
      await for (final chunk in response.timeout(const Duration(seconds: 30))) {
        data.addAll(chunk);
        if (data.length > 256 * 1024) throw const FormatException('Metadados excedem o limite.');
      }
      final release = UpdateManifest.fromJson(jsonDecode(utf8.decode(data)) as Map<String, dynamic>);
      final asset = release.select(abis);
      if (_disposed) return;
      _refresh(() {
        _release = release;
        _asset = asset;
        _status = release.versionCode > _installed ? 'Atualização disponível' : 'Você está na versão mais recente.';
      });
      if (release.versionCode > _installed) {
        final file = File('${_directory!.path}/${release.version}-${asset.sha256}.apk');
        final length = await file.exists() ? await file.length() : 0;
        _refresh(() { _file = file; _received = length; });
      }
    } catch (error) {
      _refresh(() => _status = 'Não foi possível consultar: $error');
    } finally {
      client.close(force: true);
      _refresh(() => _busy = false);
    }
  }

  Future<void> _download() async {
    final release = _release;
    final asset = _asset;
    final file = _file;
    if (_busy || release == null || asset == null || file == null || release.versionCode <= _installed) return;
    _refresh(() {
      _busy = true;
      _downloading = true;
      _paused = false;
      _ready = false;
      _speed = 0;
      _status = 'Baixando atualização…';
    });
    final client = _newClient();
    IOSink? sink;
    try {
      var start = await file.exists() ? await file.length() : 0;
      if (start > asset.bytes) { await file.delete(); start = 0; }
      _refresh(() => _received = start);
      if (start < asset.bytes) {
        final response = await _get(client, _url('download/v${release.version}/${asset.name}'), start: start);
        if (response.statusCode == 200) {
          start = 0;
        } else if (response.statusCode == 206 && start > 0 &&
            response.headers.value(HttpHeaders.contentRangeHeader) == 'bytes $start-${asset.bytes - 1}/${asset.bytes}') {
          // O servidor confirmou exatamente a faixa solicitada.
        } else {
          throw HttpException('Resposta de download inválida: ${response.statusCode}');
        }
        var total = start;
        final clock = Stopwatch()..start();
        var previousBytes = start;
        sink = file.openWrite(mode: start > 0 ? FileMode.append : FileMode.write);
        await for (final chunk in response.timeout(const Duration(seconds: 30))) {
          if (_paused || _disposed) break;
          total += chunk.length;
          if (total > asset.bytes) throw const FormatException('APK excede o tamanho anunciado.');
          sink.add(chunk);
          if (clock.elapsedMilliseconds >= 350) {
            final speed = (total - previousBytes) * 1000 / clock.elapsedMilliseconds;
            previousBytes = total;
            clock.reset();
            _refresh(() { _received = total; _speed = speed; });
          }
        }
        await sink.flush();
        await sink.close();
        sink = null;
      }
      if (_paused || _disposed) return;
      _refresh(() { _downloading = false; _status = 'Verificando integridade…'; });
      if (await file.length() != asset.bytes) throw const FormatException('Download incompleto. Retome para continuar.');
      final digest = await sha256.bind(file.openRead()).first;
      if (digest.toString() != asset.sha256) {
        await file.delete();
        _refresh(() => _received = 0);
        throw const FormatException('SHA-256 incorreto. Baixe novamente.');
      }
      _refresh(() { _ready = true; _received = asset.bytes; _status = 'APK verificado. Pronto para instalar.'; });
    } catch (error) {
      if (!_paused && !_disposed) _refresh(() => _status = 'Falha: $error');
    } finally {
      client.close(force: true);
      if (sink != null) { try { await sink.close(); } catch (_) {} }
      var length = 0;
      try { if (await file.exists()) length = await file.length(); } catch (_) {}
      _refresh(() {
        _received = length;
        _busy = false;
        _downloading = false;
        _speed = 0;
        if (_paused) _status = 'Download pausado. Você pode retomar.';
      });
    }
  }

  void _pause() {
    _paused = true;
    _client?.close(force: true);
    _refresh(() => _status = 'Pausando…');
  }

  Future<void> _cancel() async {
    if (_busy) return;
    final file = _file;
    if (file == null) return;
    _refresh(() => _busy = true);
    try {
      if (await file.exists()) await file.delete();
      _refresh(() { _received = 0; _ready = false; _status = 'Download cancelado.'; });
    } catch (error) {
      _refresh(() => _status = 'Não foi possível remover: $error');
    } finally {
      _refresh(() => _busy = false);
    }
  }

  Future<void> _install() async {
    final file = _file;
    if (file == null || !_ready || _busy) return;
    _refresh(() => _busy = true);
    try {
      final digest = await sha256.bind(file.openRead()).first;
      if (digest.toString() != _asset!.sha256) {
        await file.delete();
        _refresh(() { _ready = false; _received = 0; });
        throw const FormatException('APK alterado. Baixe novamente.');
      }
      final result = await _native.invokeMethod<String>('install', {'path': file.path});
      _refresh(() => _status = result == 'permission'
          ? 'Autorize a instalação nesta tela do Android, volte e toque em Instalar novamente.'
          : 'Confirme a instalação no Android.');
    } catch (error) {
      _refresh(() => _status = 'Não foi possível instalar: $error');
    } finally {
      _refresh(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _client?.close(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final release = _release;
    final asset = _asset;
    return PremiumScaffold(
      appBar: const GameTopBar(title: 'Atualizações'),
      safeBottom: true,
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Versão instalada', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(AppInfo.version, style: Theme.of(context).textTheme.headlineSmall),
          Text('Arquitetura: $_architecture'),
          const Text('AL Sistemas · Tática Manager'),
        ])),
        const SizedBox(height: 12),
        SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_status),
          if (_busy && !_downloading) const LinearProgressIndicator(),
          if (release != null && asset != null && release.versionCode > _installed) ...[
            const SizedBox(height: 12),
            Text('Versão ${release.version}', style: Theme.of(context).textTheme.titleLarge),
            Text('${asset.abi} · ${(asset.bytes / 1048576).toStringAsFixed(1)} MB'),
            const SizedBox(height: 8),
            if (release.notes.isNotEmpty) Text(release.notes),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: (_received / asset.bytes).clamp(0.0, 1.0).toDouble()),
            Text('${(_received / 1048576).toStringAsFixed(1)} / ${(asset.bytes / 1048576).toStringAsFixed(1)} MB${_downloading ? ' · ${(_speed / 1024).toStringAsFixed(0)} KB/s' : ''}'),
            const SizedBox(height: 8),
            if (_downloading)
              OutlinedButton.icon(onPressed: _paused ? null : _pause, icon: const Icon(Icons.pause), label: const Text('Pausar'))
            else if (_ready)
              FilledButton.icon(onPressed: _busy ? null : _install, icon: const Icon(Icons.install_mobile), label: const Text('Instalar'))
            else
              FilledButton.icon(onPressed: _busy || _file == null ? null : _download, icon: const Icon(Icons.download), label: Text(_received > 0 ? 'Retomar download' : 'Baixar atualização')),
            if (_received > 0) TextButton(onPressed: _busy ? null : _cancel, child: const Text('Cancelar e excluir download')),
          ],
          OutlinedButton.icon(onPressed: _busy ? null : _check, icon: const Icon(Icons.refresh), label: const Text('Verificar atualizações')),
        ])),
      ]),
    );
  }
}
