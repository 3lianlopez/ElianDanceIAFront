import 'package:flutter/foundation.dart';

import '../models/editing_profile.dart';
import '../services/profile_service.dart';

class ProfileController extends ChangeNotifier {
  ProfileController({required this.service});

  final ProfileService service;

  List<EditingProfile> profiles = const [];
  String? activeProfileId;
  String? error;
  bool isLoading = true;
  bool isBusy = false;
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> load() async {
    isLoading = true;
    error = null;
    _notifyIfActive();
    try {
      final collection = await service.load();
      profiles = collection.profiles;
      activeProfileId = collection.activeProfileId;
    } catch (exception) {
      error = exception.toString();
    } finally {
      isLoading = false;
      _notifyIfActive();
    }
  }

  Future<void> save({
    String? id,
    required String name,
    required String description,
    required EditingProfileSettings settings,
  }) async {
    await _mutate(() async {
      if (id == null) {
        await service.create(
          name: name,
          description: description,
          settings: settings,
        );
      } else {
        await service.update(
          id: id,
          name: name,
          description: description,
          settings: settings,
        );
      }
    });
  }

  Future<void> activate(String id) {
    return _mutate(() => service.activate(id));
  }

  Future<void> delete(String id) {
    return _mutate(() => service.delete(id));
  }

  Future<void> _mutate(Future<void> Function() action) async {
    if (isBusy) return;
    isBusy = true;
    error = null;
    _notifyIfActive();
    try {
      await action();
      final collection = await service.load();
      profiles = collection.profiles;
      activeProfileId = collection.activeProfileId;
    } catch (exception) {
      error = exception.toString();
    } finally {
      isBusy = false;
      _notifyIfActive();
    }
  }

  void clearError() {
    if (error == null) return;
    error = null;
    _notifyIfActive();
  }

  void _notifyIfActive() {
    if (!_isDisposed) notifyListeners();
  }
}
