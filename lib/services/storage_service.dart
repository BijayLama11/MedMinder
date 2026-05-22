import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/medication.dart';

class StorageService {
  static const String _medicationsKey = 'medications';
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _userNameKey = 'user_name';
  static const String _userEmailKey = 'user_email';

  // ─── Medications ────────────────────────────────────────────

  static Future<void> saveMedication(Medication medication) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await getMedications();
    existing.add(medication);
    final jsonList = existing.map((m) => jsonEncode(m.toJson())).toList();
    await prefs.setStringList(_medicationsKey, jsonList);
  }

  static Future<List<Medication>> getMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_medicationsKey) ?? [];
    final meds = jsonList
        .map((json) => Medication.fromJson(jsonDecode(json)))
        .toList();
    // Auto-reset doses if it's a new day
    return _resetIfNewDay(meds);
  }

  // Check if it's a new day and reset all dose slots
  static List<Medication> _resetIfNewDay(List<Medication> meds) {
    final today = _todayString();
    final needsReset = meds.any((m) => m.lastResetDate != today);
    if (!needsReset) return meds;

    final reset = meds.map((m) {
      if (m.lastResetDate == today) return m;
      final resetSlots = m.doseSlots
          .map((s) => DoseSlot(time: s.time))
          .toList();
      return m.copyWith(doseSlots: resetSlots, lastResetDate: today);
    }).toList();

    // Save the reset state
    _saveMedicationList(reset);
    return reset;
  }

  static Future<void> _saveMedicationList(List<Medication> meds) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = meds.map((m) => jsonEncode(m.toJson())).toList();
    await prefs.setStringList(_medicationsKey, jsonList);
  }

  // Mark a specific dose slot as taken
  static Future<void> markSlotAsTaken(String medId, int slotIndex) async {
    final meds = await getMedications();
    final now = TimeOfDay.now();
    final takenAt = '${now.hour}:${now.minute.toString().padLeft(2, '0')}';

    final updated = meds.map((m) {
      if (m.id != medId) return m;
      final updatedSlots = List<DoseSlot>.from(m.doseSlots);
      updatedSlots[slotIndex] = updatedSlots[slotIndex].copyWith(
        taken: true,
        takenAt: takenAt,
      );
      return m.copyWith(doseSlots: updatedSlots);
    }).toList();

    await _saveMedicationList(updated);
  }

  static Future<void> deleteMedication(String id) async {
    final meds = await getMedications();
    meds.removeWhere((m) => m.id == id);
    await _saveMedicationList(meds);
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_medicationsKey);
  }

  static String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  // ─── Auth ────────────────────────────────────────────────────

  static Future<void> saveUser({
    required String name,
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isLoggedInKey, true);
    await prefs.setString(_userNameKey, name);
    await prefs.setString(_userEmailKey, email);
    await prefs.setString('user_password', password);
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isLoggedInKey) ?? false;
  }

  static Future<String> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey) ?? 'User';
  }

  static Future<String> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey) ?? '';
  }

  static Future<String> getUserPassword() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_password') ?? '';
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isLoggedInKey, false);
  }

  static Future<void> updateMedication(Medication updated) async {
    final meds = await getMedications();
    final updatedList = meds.map((m) {
      return m.id == updated.id ? updated : m;
    }).toList();
    await _saveMedicationList(updatedList);
  }
}
