import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../data/app_config.dart';
import '../models/sms_template.dart';
import 'core/template_engine.dart';
import 'core/template_merger.dart';
import 'core/template_validator.dart';
import 'storage_service.dart';

enum TemplateUpdateStatus { updated, upToDate, offline, rejected, error }

class TemplateUpdateResult {
  final TemplateUpdateStatus status;
  final int added;
  final int changed;
  final List<TemplateIssue> issues;
  final String? message;
  const TemplateUpdateResult(this.status,
      {this.added = 0, this.changed = 0, this.issues = const [], this.message});
}

/// Owns the template set: bundled baseline + cached Git OTA manifest + user
/// templates, merged with [TemplateMerger]. Shared by Android and iOS.
class TemplateService extends GetxService {
  final StorageService _storage = Get.find();
  final http.Client _http;
  TemplateService({http.Client? client}) : _http = client ?? http.Client();

  final engine = TemplateEngine();

  List<SmsTemplate> _bundled = [];
  List<SmsTemplate> _remote = [];
  final userTemplates = <SmsTemplate>[].obs;

  /// Effective (merged) templates, enabled or not.
  final templates = <SmsTemplate>[].obs;
  final conflicts = <TemplateConflict>[].obs;

  /// Explicit per-template enable/disable choices (id -> enabled).
  final toggles = <String, bool>{}.obs;

  final checking = false.obs;
  final remoteManifestVersion = 0.obs;
  final lastCheck = Rxn<DateTime>();
  final lastResult = Rxn<TemplateUpdateResult>();

  /// Bumped whenever the effective set changes (listeners re-parse review queue).
  final revision = 0.obs;

  Future<TemplateService> init() async {
    final raw = await rootBundle.loadString('assets/templates/baseline_templates.json');
    final v = TemplateValidator.validateManifest(jsonDecode(raw),
        origin: TemplateOrigin.bundled);
    _bundled = v.templates;

    final cached = _storage.read<String>(StorageKeys.remoteManifest);
    if (cached != null) {
      // Re-validate the cache: the app may have been updated since it was stored.
      final rv = TemplateValidator.validateManifest(_safeDecode(cached));
      if (rv.ok) {
        _remote = rv.templates;
        remoteManifestVersion.value = rv.manifestVersion;
      }
    }
    userTemplates.assignAll(_storage
        .readList(StorageKeys.userTemplates)
        .map((j) => SmsTemplate.fromJson(j, origin: TemplateOrigin.user)));
    toggles.assignAll(_storage
        .readMap(StorageKeys.templateToggles)
        .map((k, v) => MapEntry(k, v == true)));
    final lc = _storage.read<String>(StorageKeys.templateLastCheck);
    lastCheck.value = lc == null ? null : DateTime.tryParse(lc);
    _rebuild();
    return this;
  }

  static Object? _safeDecode(String s) {
    try {
      return jsonDecode(s);
    } catch (_) {
      return null;
    }
  }

  bool isEnabled(SmsTemplate t) => toggles[t.id] ?? t.enabledByDefault;

  List<SmsTemplate> get activeTemplates =>
      templates.where(isEnabled).toList(growable: false);

  void setEnabled(SmsTemplate t, bool enabled) {
    toggles[t.id] = enabled;
    _storage.write(StorageKeys.templateToggles, Map<String, bool>.of(toggles));
    revision.value++;
  }

  void _rebuild() {
    final r = TemplateMerger.merge(
        bundled: _bundled, remote: _remote, user: userTemplates);
    r.effective.sort((a, b) {
      final p = a.providerName.compareTo(b.providerName);
      return p != 0 ? p : a.id.compareTo(b.id);
    });
    templates.assignAll(r.effective);
    conflicts.assignAll(r.conflicts);
    engine.clearCache();
    revision.value++;
  }

  /// Non-blocking launch refresh: only if enabled and the interval elapsed.
  void refreshInBackground() {
    final last = lastCheck.value;
    if (last != null &&
        DateTime.now().difference(last) < AppConfig.templateRefreshInterval) {
      return;
    }
    unawaited(checkForUpdates());
  }

  /// Fetches the Git-hosted manifest, validates it and applies it if newer.
  /// Never throws; on any failure the cached/bundled set stays active.
  Future<TemplateUpdateResult> checkForUpdates({bool force = false}) async {
    if (checking.value) {
      return const TemplateUpdateResult(TemplateUpdateStatus.error,
          message: 'busy');
    }
    checking.value = true;
    try {
      final uri = Uri.parse(AppConfig.templateManifestUrl);
      if (uri.scheme != 'https') {
        return _finish(const TemplateUpdateResult(TemplateUpdateStatus.rejected,
            message: 'Manifest URL must use HTTPS'));
      }
      final res = await _http
          .get(uri, headers: {'Accept': 'application/json', 'Cache-Control': 'no-cache'})
          .timeout(AppConfig.networkTimeout);
      if (res.statusCode != 200) {
        return _finish(TemplateUpdateResult(TemplateUpdateStatus.error,
            message: 'HTTP ${res.statusCode}'));
      }
      if (res.bodyBytes.length > AppConfig.maxRemotePayloadBytes) {
        return _finish(const TemplateUpdateResult(TemplateUpdateStatus.rejected,
            message: 'Manifest too large'));
      }
      final body = utf8.decode(res.bodyBytes);
      final v = TemplateValidator.validateManifest(_safeDecode(body));
      if (!v.ok) {
        return _finish(TemplateUpdateResult(TemplateUpdateStatus.rejected,
            message: v.fatal, issues: v.issues));
      }
      lastCheck.value = DateTime.now();
      _storage.write(StorageKeys.templateLastCheck,
          lastCheck.value!.toIso8601String());
      if (!force && v.manifestVersion <= remoteManifestVersion.value) {
        return _finish(TemplateUpdateResult(TemplateUpdateStatus.upToDate,
            issues: v.issues));
      }
      final before = {for (final t in templates) t.id: t.version};
      _remote = v.templates;
      remoteManifestVersion.value = v.manifestVersion;
      await _storage.write(StorageKeys.remoteManifest, body);
      _rebuild();
      var added = 0, changed = 0;
      for (final t in templates) {
        final old = before[t.id];
        if (old == null) {
          added++;
        } else if (old != t.version) {
          changed++;
        }
      }
      return _finish(TemplateUpdateResult(TemplateUpdateStatus.updated,
          added: added, changed: changed, issues: v.issues));
    } on TimeoutException {
      return _finish(const TemplateUpdateResult(TemplateUpdateStatus.offline));
    } catch (e) {
      final offline = e.toString().contains('SocketException') ||
          e.toString().contains('ClientException');
      return _finish(TemplateUpdateResult(
          offline ? TemplateUpdateStatus.offline : TemplateUpdateStatus.error,
          message: offline ? null : '$e'));
    } finally {
      checking.value = false;
    }
  }

  TemplateUpdateResult _finish(TemplateUpdateResult r) {
    lastResult.value = r;
    return r;
  }

  // ---- user templates -------------------------------------------------------

  void saveUserTemplate(SmsTemplate t) {
    final u = t.copyWith(origin: TemplateOrigin.user);
    final i = userTemplates.indexWhere((e) => e.id == u.id);
    i >= 0 ? userTemplates[i] = u : userTemplates.add(u);
    _persistUser();
  }

  void deleteUserTemplate(String id) {
    userTemplates.removeWhere((e) => e.id == id);
    _persistUser();
  }

  /// Creates an editable user copy that overrides an upstream template.
  SmsTemplate forkForEditing(SmsTemplate upstream) {
    if (upstream.origin == TemplateOrigin.user) return upstream;
    return upstream.copyWith(
      id: 'user_${upstream.id}',
      origin: TemplateOrigin.user,
      overridesId: upstream.id,
      baseVersion: upstream.version,
    );
  }

  /// Conflict resolution: keep the user's rules but acknowledge the update.
  void keepMine(TemplateConflict c) =>
      saveUserTemplate(c.userTemplate.copyWith(baseVersion: c.upstream.version));

  /// Conflict resolution: drop the customization and use the upstream template.
  void useUpdated(TemplateConflict c) => deleteUserTemplate(c.userTemplate.id);

  void _persistUser() {
    _storage.writeList(
        StorageKeys.userTemplates, userTemplates.map((e) => e.toJson()));
    _rebuild();
  }

  void replaceToggles(Map<String, bool> map) {
    toggles.assignAll(map);
    _storage.write(StorageKeys.templateToggles, Map<String, bool>.of(toggles));
    revision.value++;
  }

  /// Used by backup restore.
  void replaceUserTemplates(List<SmsTemplate> list) {
    userTemplates.assignAll(list);
    _persistUser();
  }
}
