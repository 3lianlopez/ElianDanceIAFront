import 'package:flutter/foundation.dart';

import '../models/workflow_selection.dart';

class WorkflowController extends ChangeNotifier {
  PublishingPlatform? selectedPlatform;
  VideoCategory? selectedCategory;
  GamePreset? selectedGame;

  bool get isEditorReady =>
      selectedPlatform != null &&
      selectedCategory != null &&
      (selectedCategory != VideoCategory.gaming || selectedGame != null);

  String get selectedWorkflowId {
    return selectedGame?.workflowId ?? 'tiktok_dance';
  }

  bool isAvailable(VideoCategory category) {
    final platform = selectedPlatform;
    return platform != null && isWorkflowAvailable(platform, category);
  }

  void selectPlatform(PublishingPlatform platform) {
    selectedPlatform = platform;
    selectedCategory = null;
    selectedGame = null;
    notifyListeners();
  }

  bool selectCategory(VideoCategory category) {
    if (!isAvailable(category)) return false;
    selectedCategory = category;
    selectedGame = null;
    notifyListeners();
    return true;
  }

  bool selectGame(GamePreset game) {
    if (selectedPlatform == null || selectedCategory != VideoCategory.gaming) {
      return false;
    }
    selectedGame = game;
    notifyListeners();
    return true;
  }

  void backToPlatforms() {
    selectedPlatform = null;
    selectedCategory = null;
    selectedGame = null;
    notifyListeners();
  }

  void backToCategories() {
    selectedCategory = null;
    selectedGame = null;
    notifyListeners();
  }

  void backToGameSelection() {
    if (selectedGame == null) return;
    selectedGame = null;
    notifyListeners();
  }

  void reset() {
    if (selectedPlatform == null && selectedCategory == null) return;
    selectedPlatform = null;
    selectedCategory = null;
    selectedGame = null;
    notifyListeners();
  }
}
