import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';
import 'package:nfc_manager/nfc_manager_ios.dart';

import '../widgets/feature_shared_widgets.dart';

/// Parsed summary of a discovered NFC tag.
class ScannedNfcTag {
  const ScannedNfcTag({
    required this.timestamp,
    required this.uid,
    required this.technologies,
    required this.ndefSummary,
  });

  final DateTime timestamp;
  final String uid;
  final List<String> technologies;
  final List<String> ndefSummary;
}

/// Screen for checking NFC availability and scanning NFC/NDEF tags.
class NfcScreen extends StatefulWidget {
  const NfcScreen({super.key});

  @override
  State<NfcScreen> createState() => _NfcScreenState();
}

class _NfcScreenState extends State<NfcScreen> {
  NfcAvailability? _availability;
  bool _isSessionActive = false;
  bool _checking = false;
  String? _errorMessage;
  final List<ScannedNfcTag> _history = [];

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _checkAvailability();
  }

  @override
  void dispose() {
    if (_isSessionActive && _isMobilePlatform) {
      NfcManager.instance.stopSession().catchError((_) {});
    }
    super.dispose();
  }

  Future<void> _checkAvailability() async {
    if (!_isMobilePlatform) {
      setState(() => _availability = NfcAvailability.unsupported);
      return;
    }

    setState(() {
      _checking = true;
      _errorMessage = null;
    });
    try {
      final availability = await NfcManager.instance.checkAvailability();
      if (mounted) {
        setState(() {
          _availability = availability;
          _checking = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _availability = NfcAvailability.unsupported;
          _checking = false;
          _errorMessage = 'Erreur vérification NFC : $e';
        });
      }
    }
  }

  Future<void> _toggleSession() async {
    if (!_isMobilePlatform) return;
    setState(() => _errorMessage = null);

    if (_isSessionActive) {
      await NfcManager.instance.stopSession();
      if (mounted) setState(() => _isSessionActive = false);
      return;
    }

    try {
      final availability = await NfcManager.instance.checkAvailability();
      if (!mounted) return;
      setState(() => _availability = availability);

      if (availability != NfcAvailability.enabled) {
        setState(() {
          _errorMessage = availability == NfcAvailability.disabled
              ? 'Le NFC est désactivé dans les paramètres de l\'appareil.'
              : 'Le NFC n\'est pas supporté sur cet appareil.';
        });
        return;
      }

      setState(() => _isSessionActive = true);
      await NfcManager.instance.startSession(
        pollingOptions: const {
          NfcPollingOption.iso14443,
          NfcPollingOption.iso15693,
          NfcPollingOption.iso18092,
        },
        alertMessageIos: 'Approchez un tag NFC de l\'appareil',
        onDiscovered: (NfcTag tag) async {
          final parsed = _parseTag(tag);
          if (mounted) {
            setState(() {
              _history.insert(0, parsed);
              _isSessionActive = false;
            });
          }
          await NfcManager.instance.stopSession(
            alertMessageIos: 'Tag NFC détecté',
          );
        },
        onSessionErrorIos: (error) {
          if (mounted) {
            setState(() {
              _isSessionActive = false;
              _errorMessage = 'Session NFC interrompue : ${error.message}';
            });
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSessionActive = false;
          _errorMessage = 'Impossible de démarrer la lecture NFC : $e';
        });
      }
    }
  }

  ScannedNfcTag _parseTag(NfcTag tag) {
    var uid = 'Inconnu';
    var techs = <String>[];
    final ndefLines = <String>[];

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidTag = NfcTagAndroid.from(tag);
      if (androidTag != null) {
        uid = androidTag.id
            .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
            .join(':');
        techs = androidTag.techList
            .map((t) => t.split('.').last)
            .toList(growable: false);
      }

      final ndef = NdefAndroid.from(tag);
      if (ndef != null) {
        ndefLines.add('Type NDEF : ${ndef.type} (max ${ndef.maxSize} octets)');
        final msg = ndef.cachedNdefMessage;
        if (msg != null) {
          for (final record in msg.records) {
            ndefLines.add(_decodePayload(record.payload));
          }
        }
      }
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ndefIos = NdefIos.from(tag);
      if (ndefIos != null) {
        techs = ['NDEF (iOS)'];
        final msg = ndefIos.cachedNdefMessage;
        if (msg != null) {
          for (final record in msg.records) {
            ndefLines.add(_decodePayload(record.payload));
          }
        }
      }
    }

    if (ndefLines.isEmpty) {
      ndefLines.add('Aucune donnée NDEF lisible');
    }

    return ScannedNfcTag(
      timestamp: DateTime.now(),
      uid: uid,
      technologies: techs,
      ndefSummary: ndefLines,
    );
  }

  String _decodePayload(Uint8List payload) {
    if (payload.isEmpty) return '(Vide)';
    try {
      // NDEF Text Record often starts with a status byte + language code (e.g. 'en').
      final status = payload.first;
      final langLen = status & 0x3F;
      if (langLen > 0 && payload.length > langLen + 1) {
        return utf8.decode(payload.sublist(langLen + 1), allowMalformed: true);
      }
      return utf8.decode(payload, allowMalformed: true);
    } catch (_) {
      return payload
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join(' ');
    }
  }

  String _availabilityLabel(NfcAvailability? availability) {
    return switch (availability) {
      NfcAvailability.enabled => 'Activé et prêt',
      NfcAvailability.disabled => 'Désactivé',
      NfcAvailability.unsupported => 'Non supporté sur cette plateforme',
      null => 'Vérification...',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEnabled = _availability == NfcAvailability.enabled;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_errorMessage != null) ...[
          StatusBanner(
            icon: Icons.nfc_rounded,
            title: 'NFC',
            message: _errorMessage!,
            color: theme.colorScheme.error,
          ),
          const SizedBox(height: 12),
        ],
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.orange.withValues(alpha: 0.14),
                      child: const Icon(
                        Icons.nfc_rounded,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lecteur NFC',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Statut : ${_availabilityLabel(_availability)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isEnabled
                                  ? Colors.green
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _checking ? null : _checkAvailability,
                      tooltip: 'Actualiser le statut',
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isMobilePlatform ? _toggleSession : null,
                    icon: Icon(
                      _isSessionActive
                          ? Icons.stop_rounded
                          : Icons.contactless_rounded,
                    ),
                    label: Text(
                      _isSessionActive
                          ? 'Arrêter l\'écoute NFC'
                          : 'Démarrer la lecture NFC',
                    ),
                  ),
                ),
                if (_isSessionActive) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 6),
                  Text(
                    'Approchez un tag ou une carte NFC du dos du téléphone...',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_history.isEmpty)
          StatusBanner(
            icon: Icons.contactless_outlined,
            title: _isMobilePlatform ? 'En attente de tag' : 'Mode bureau',
            message: _isMobilePlatform
                ? 'Démarrez une session puis approchez un badge ou tag NFC.'
                : 'La lecture matérielle NFC nécessite un appareil Android ou iOS compatible.',
            color: theme.colorScheme.primary,
          )
        else
          ..._history.map(
            (item) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'UID : ${item.uid}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          item.timestamp.toLocal().toString().split('.').first,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    if (item.technologies.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: item.technologies
                            .map((t) => Chip(
                                  label: Text(t),
                                  visualDensity: VisualDensity.compact,
                                ))
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 6),
                    ...item.ndefSummary.map(
                      (line) => Text(
                        line,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
