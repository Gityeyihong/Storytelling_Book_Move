import 'package:huaben/core/database/database.dart';
import 'scene_manager.dart';
import 'emotion_tracker.dart';
import 'world_entry_selector.dart';
import 'narrative_director.dart';
import 'template_builder.dart';

class PromptService {
  final SceneManager sceneManager;
  final EmotionTracker emotionTracker;
  final WorldEntrySelector worldEntrySelector;
  final NarrativeDirector narrativeDirector;
  final TemplateBuilder templateBuilder;

  PromptService({
    SceneManager? sceneManager,
    EmotionTracker? emotionTracker,
    WorldEntrySelector? worldEntrySelector,
    NarrativeDirector? narrativeDirector,
    TemplateBuilder? templateBuilder,
  })  : sceneManager = sceneManager ?? SceneManager(),
        emotionTracker = emotionTracker ?? EmotionTracker(),
        worldEntrySelector = worldEntrySelector ?? WorldEntrySelector(),
        narrativeDirector = narrativeDirector ?? NarrativeDirector(),
        templateBuilder = templateBuilder ?? TemplateBuilder();

  String buildPrompt({
    required String characterPersonality,
    required List<WorldEntry> worldEntries,
    String? highlights,
    required String userMessage,
  }) {
    narrativeDirector.evaluatePhase(
      messageCount: 0,
      sentiment: emotionTracker.currentSentiment,
      trustLevel: emotionTracker.trustLevel,
    );

    final sceneDescription = sceneManager.generateSceneDescription();
    final relationshipDescription =
        emotionTracker.generateRelationshipDescription();
    final narrativeGuidance = narrativeDirector.generateNarrativeGuidance();

    final selectedEntries = worldEntrySelector.selectEntries(
      worldEntries,
      messageContent: userMessage,
      sceneData: {
        'location': sceneManager.sceneState.location,
        'timeOfDay': sceneManager.sceneState.timeOfDay,
        'weather': sceneManager.sceneState.weather,
      },
    );

    final entryContents =
        selectedEntries.map((e) => e.content).toList();

    return templateBuilder.buildPrompt(
      characterPersonality: characterPersonality,
      sceneDescription: sceneDescription,
      relationshipDescription: relationshipDescription,
      highlights: highlights,
      worldEntries: entryContents,
      narrativeGuidance: narrativeGuidance,
      userMessage: userMessage,
    );
  }
}
