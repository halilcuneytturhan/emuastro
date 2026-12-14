import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../astro/ephemeris.dart' show positions;
import '../astro/interpret.dart';
import '../data/sample.dart';
import '../l10n.dart';

/// Supabase bağlantısı. Varsayılan olarak EmuAstro projesine bağlanır
/// (publishable anahtar gizli değildir; erişim RLS ile korunur).
/// Başka proje için: --dart-define-from-file=supabase_config.json
class Backend {
  static const _url = String.fromEnvironment('SUPABASE_URL',
      defaultValue: 'https://kdetlfanhyoezdjpyfli.supabase.co');
  static const _key = String.fromEnvironment('SUPABASE_ANON_KEY',
      defaultValue: 'sb_publishable_yhmRDXUXH4j0FnOXSwzzUQ_jB9holV9');
  static bool enabled = false;

  static SupabaseClient get _c => Supabase.instance.client;

  static Future<void> init() async {
    if (_url.isEmpty || _key.isEmpty) return;
    try {
      await Supabase.initialize(url: _url, anonKey: _key);
      if (_c.auth.currentSession == null) await _c.auth.signInAnonymously();
      enabled = true;
    } catch (e) {
      debugPrint('BACKEND INIT ERROR: $e');
      enabled = false;
      return;
    }
    // Profil eşitlemesi başarısız olsa da (ör. çevrimdışı) sunucu açık kalır.
    if (app.onboarded) unawaited(syncProfile().catchError((_) {}));
  }

  /// Oturum yoksa (ör. hesap silindikten sonra) yeni anonim oturum açar.
  static Future<void> _ensureSession() async {
    if (_c.auth.currentSession == null) await _c.auth.signInAnonymously();
  }

  /// Hesabı ve sunucudaki tüm verileri kalıcı siler, sonra oturumu kapatır.
  static Future<void> deleteAccount() async {
    if (!enabled) return;
    if (_c.auth.currentSession == null) return;
    await _c.functions.invoke('delete-account', method: HttpMethod.post);
    await _c.auth.signOut().catchError((_) {});
  }

  /// Kullanıcı adının başkasında olup olmadığına bakar.
  static Future<bool> usernameTaken(String u) async {
    if (!enabled) return false;
    await _ensureSession();
    final r = await _c.rpc('find_user', params: {'uname': u}) as List;
    return r.isNotEmpty && r.first['id'] != _uid();
  }

  static String _uid() => _c.auth.currentUser!.id;

  /// RevenueCat app_user_id: Supabase kullanıcı kimliği (webhook bununla eşleşir).
  static String? get userId => enabled ? _c.auth.currentUser?.id : null;

  static String phoneHash(String raw) {
    var d = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.startsWith('0')) d = '90${d.substring(1)}';
    if (d.length == 10) d = '90$d';
    return sha256.convert(utf8.encode(d)).toString();
  }

  /// Yerel profili sunucuya yazar, sunucudaki Premium süresini okur.
  static Future<void> syncProfile() async {
    if (!enabled || !app.onboarded) return;
    final p = app.profile;
    try {
      await _ensureSession();
      await _c.from('profiles').upsert({
        'id': _uid(),
        'name': p.name,
        'username': app.username,
        'birth_local': p.local.toIso8601String(),
        'birth_place': p.place,
        if (app.phone != null) 'phone_hash': phoneHash(app.phone!),
      });
      // Saat bilinmiyor bilgisi ayrı yazılır: sunucuda 006 sütunu henüz yoksa
      // yalnız bu çağrı başarısız olur, profil eşitlemesi bozulmaz.
      try {
        await _c.from('profiles').update({'birth_time_known': p.timeKnown}).eq('id', _uid());
      } catch (_) {}
      final row = await _c
          .from('profiles')
          .select('premium_until, bonus_until')
          .eq('id', _uid())
          .single();
      // Elçi rozeti: kaç arkadaş davet koduyla katıldı (fonksiyon yoksa sessizce geç).
      try {
        app.setInvites(await _c.rpc('my_invite_count') as int);
      } catch (_) {}
      final bu = row['bonus_until'] as String?;
      app.setBonus(bu == null ? null : DateTime.parse(bu).toLocal());
      final pu = row['premium_until'] as String?;
      if (pu != null) {
        final t = DateTime.parse(pu);
        if (app.trialUntil == null || t.isAfter(app.trialUntil!)) {
          app.startTrial(t.difference(DateTime.now()).inMinutes ~/ 1440 + 1);
        }
      }
    } catch (e) {
      debugPrint('BACKEND PROFILE SYNC ERROR: $e');
      rethrow;
    }
  }

  /// Kullanıcının davet kodu (sunucu üretir, kalıcıdır).
  static Future<String> myRefCode() async {
    await _ensureSession();
    await syncProfile();
    return await _c.rpc('my_ref_code') as String;
  }

  /// Davet kodunu kullanır: ok | invalid | self | used | old | auth
  static Future<String> redeemRefCode(String code) async {
    await _ensureSession();
    await syncProfile();
    return await _c.rpc('redeem_ref_code', params: {'code': code}) as String;
  }

  /// Rehberdeki numaraların yalnız hash'ini gönderir; eşleşenleri döner.
  static Future<List<Map<String, dynamic>>> matchContacts(
      List<String> phones) async {
    await _ensureSession();
    final res = await _c.rpc('match_contacts',
        params: {'hashes': phones.map(phoneHash).toSet().toList()});
    return (res as List).cast<Map<String, dynamic>>();
  }

  /// Gemini destekli sohbet (Edge Function: astro-chat).
  /// Ödüllü reklam izlendi: bugüne +1 soru ister (ad-claim; günde en fazla 3, aynı reklam iki kez sayılmaz).
  static Future<void> claimAd(String? adId) async {
    await _ensureSession();
    await _c.functions.invoke('ad-claim', body: {'adId': adId});
  }

  static Future<String> ask(String q) async {
    final c = app.chart;
    final d = app.day;
    final summary = chatSummary(c, d, DateTime.now());
    await _ensureSession();
    final r = await _c.functions
        .invoke('astro-chat', body: {
      'question': q,
      'chartSummary': summary,
      'lang': L.en ? 'en' : 'tr',
    });
    final data = r.data as Map<String, dynamic>;
    if (data['error'] != null) throw Exception(data['error']);
    return data['answer'] as String;
  }
}

/// Sohbet için harita özeti. Doğum haritası ile BUGÜNÜN gökyüzü ayrı bölümlerde
/// gönderilir; böylece model transitleri uydurmaz (ör. doğum Güneşi'ni transit sanmaz).
String chatSummary(Chart c, Daily d, DateTime now) {
  String pos(String id, int sign, double deg, bool retro) =>
      '${planetName[id] ?? id} ${signs[sign]} ${deg.floor()}°${retro ? ' (retro)' : ''}';
  final noon = DateTime(now.year, now.month, now.day, 12);
  final sky = positions(noon.toUtc());
  final sun = sky.firstWhere((p) => p.id == 'sun'), moon = sky.firstWhere((p) => p.id == 'moon');
  final elong = (moon.lon - sun.lon) % 360;
  final phase = elong < 22.5 || elong >= 337.5
      ? 'Yeniay'
      : elong < 67.5
          ? 'Büyüyen hilal'
          : elong < 112.5
              ? 'İlk dördün'
              : elong < 157.5
                  ? 'Büyüyen Ay'
                  : elong < 202.5
                      ? 'Dolunay'
                      : elong < 247.5
                          ? 'Küçülen Ay'
                          : elong < 292.5
                              ? 'Son dördün'
                              : 'Küçülen hilal';
  final hits = transitHits(c, noon).take(6);
  final cats = scoreCats;
  return [
    'DOĞUM HARİTASI (kişiye ait, değişmez; bunları "transit" diye anma):',
    if (c.timeKnown) ...[
      'Güneş ${c.signName('sun')}, Ay ${c.signName('moon')}, Yükselen ${c.signName('asc')}',
      for (final p in c.planets) '${pos(p.id, p.sign, p.degInSign, p.retro)}, ${c.house(p.lon)}. ev',
    ] else ...[
      'DOĞUM SAATİ BİLİNMİYOR: Yükselen ve evler hesaplanamaz; Yükselen burçtan ve ev numaralarından ASLA söz etme, uydurma.',
      'Güneş ${c.signName('sun')}, Ay ${c.moonSure ? c.signName('moon') : 'kesin değil (o gün burç değiştirdi)'}',
      for (final p in c.planets)
        if (p.id != 'moon' || c.moonSure) pos(p.id, p.sign, p.degInSign, p.retro),
    ],
    '',
    'BUGÜNÜN GÖKYÜZÜ (${now.day}.${now.month}.${now.year}; gerçek transitler, transit söylerken YALNIZ bunları kullan):',
    for (final p in sky)
      if (p.id != 'lilith') c.timeKnown ? '${pos(p.id, p.sign, p.degInSign, p.retro)}, kişinin ${c.house(p.lon)}. evinden geçiyor' : pos(p.id, p.sign, p.degInSign, p.retro),
    'Ay evresi: $phase',
    '',
    'BUGÜN HARİTAYA ETKİLER (transit gezegen ile doğum gezegeni arasındaki açılar):',
    if (hits.isEmpty) 'Güçlü bir etki yok; sakin bir gün.',
    for (final h in hits) '${aspectPhrase(h.transit, h.natal, h.asp)} (orb ${h.orb.toStringAsFixed(1)}°)',
    '',
    'GÜNÜN SKORLARI: ${[for (var i = 0; i < d.scores.length && i < cats.length; i++) '${cats[i].$1} %${d.scores[i]}'].join(', ')}',
    'Kaçın: ${d.never}',
    'Yap: ${d.todo}',
  ].join('\n');
}
