package com.derpygecko.lifebuddy.map;

import com.derpygecko.lifebuddy.ai.dto.ActiveJourney;
import com.derpygecko.lifebuddy.ai.dto.ActiveQuest;
import com.derpygecko.lifebuddy.ai.dto.AiProcessResponse;
import com.derpygecko.lifebuddy.ai.dto.QuestToCreate;
import com.derpygecko.lifebuddy.guide.QuestGateway;
import com.derpygecko.lifebuddy.guide.dto.AppliedChanges;
import com.derpygecko.lifebuddy.guide.dto.MapTileSummary;
import com.derpygecko.lifebuddy.guide.dto.QuestSummary;
import com.derpygecko.lifebuddy.user.User;
import com.derpygecko.lifebuddy.user.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.*;

@Service
@RequiredArgsConstructor
public class MapService implements QuestGateway {

    static final String JOURNEY_ACTIVE = "ACTIVE";
    static final Set<QuestStatus> QUEST_IN_PROGRESS = Set.of(QuestStatus.OPEN, QuestStatus.SWORN);
    static final String DEFAULT_TILE_TYPE = "GENERAL";

    private static final int[][] HEX_DIRECTIONS = {
            {1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, -1}, {-1, 1}
    };

    private static final List<String> DEFAULT_TILE_TYPES = List.of(
            "FOREST", "LIBRARY", "GYM", "MOUNTAIN", "GARDEN"
    );

    private final JourneyRepository journeyRepository;
    private final QuestRepository questRepository;
    private final UserRepository userRepository;
    private final QuestCompletionService questCompletionService;

    @Override
    @Transactional(readOnly = true)
    public List<ActiveQuest> activeQuests(Long userId) {
        return questRepository.findByJourneyUserIdAndStatusIn(userId, QUEST_IN_PROGRESS).stream()
                .map(q -> new ActiveQuest(q.getId(), q.getTitle()))
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public List<ActiveJourney> activeJourneys(Long userId) {
        return journeyRepository.findByUserId(userId).stream()
                .filter(j -> JOURNEY_ACTIVE.equals(j.getStatus()))
                .map(j -> new ActiveJourney(j.getId(), j.getTitle(), j.getTileType()))
                .toList();
    }

    @Override
    public List<String> availableTileTypes() {
        return DEFAULT_TILE_TYPES;
    }

    @Override
    @Transactional
    public AppliedChanges applyAiResult(Long userId, AiProcessResponse aiResult) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found"));

        List<QuestSummary> updatedQuests = new ArrayList<>();

        // 1. Mark completed quests (only the user's own active ones)
        for (Long completedId : aiResult.questsCompletedIds()) {
            questRepository.findByIdAndJourneyUserId(completedId, userId)
                    .filter(q -> QUEST_IN_PROGRESS.contains(q.getStatus()))
                    .ifPresent(q -> {
                        q.getTrials().forEach(trial -> trial.setDone(true));
                        try {
                            questCompletionService.complete(userId, q);
                            updatedQuests.add(new QuestSummary(q.getId(), q.getTitle(), q.getStatus().name()));
                        } catch (ResponseStatusException ignored) {
                            // AI chat completion must not abort the rest of the interaction.
                        }
                    });
        }

        // 2. Add quests to one of the user's journeys, or create a new journey
        Journey affectedJourney = null;
        boolean isNewJourney = false;
        if (aiResult.targetJourneyId() != null) {
            affectedJourney = journeyRepository.findByIdAndUserId(aiResult.targetJourneyId(), userId)
                    .orElse(null);
        } else if (aiResult.journeyTitle() != null && !aiResult.journeyTitle().isBlank()) {
            int[] coords = findNextFreeHex(userId);
            affectedJourney = new Journey();
            affectedJourney.setUser(user);
            affectedJourney.setTitle(aiResult.journeyTitle().strip());
            affectedJourney.setTileType(DEFAULT_TILE_TYPES.contains(aiResult.selectedTileType())
                    ? aiResult.selectedTileType()
                    : DEFAULT_TILE_TYPE);
            affectedJourney.setCoordQ(coords[0]);
            affectedJourney.setCoordR(coords[1]);
            affectedJourney = journeyRepository.save(affectedJourney);
            isNewJourney = true;
        }

        if (affectedJourney != null) {
            for (QuestToCreate qtc : aiResult.questsToCreate()) {
                if (qtc.title() == null || qtc.title().isBlank()) {
                    continue;
                }
                Quest quest = new Quest();
                quest.setJourney(affectedJourney);
                quest.setTitle(qtc.title().strip());
                quest.setCategory(qtc.category());
                affectedJourney.getQuests().add(quest);
                Quest saved = questRepository.save(quest);
                updatedQuests.add(new QuestSummary(saved.getId(), saved.getTitle(), saved.getStatus().name()));
            }
        }

        MapTileSummary newMapTile = isNewJourney
                ? new MapTileSummary(
                affectedJourney.getId(),
                affectedJourney.getTileType(),
                affectedJourney.getCoordQ(),
                affectedJourney.getCoordR(),
                0)
                : null;

        return new AppliedChanges(updatedQuests, newMapTile);
    }

    @Transactional(readOnly = true)
    public List<MapDtos.HexTileDto> getUserMap(Long userId) {
        return journeyRepository.findByUserId(userId).stream()
                .map(this::toHexTileDto)
                .toList();
    }

    @Transactional(readOnly = true)
    public MapDtos.JourneyDetailDto getJourneyDetails(Long userId, Long journeyId) {
        Journey journey = journeyRepository.findByIdAndUserId(journeyId, userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Journey not found"));

        List<MapDtos.QuestDto> active = new ArrayList<>();
        List<MapDtos.QuestDto> completed = new ArrayList<>();

        for (Quest q : journey.getQuests()) {
            MapDtos.QuestDto dto = toQuestDto(q);
            if (q.getStatus() == QuestStatus.FULFILLED) {
                completed.add(dto);
            } else {
                active.add(dto);
            }
        }

        return new MapDtos.JourneyDetailDto(
                journey.getId(), journey.getTitle(), journey.getTileType(),
                journey.getCoordQ(), journey.getCoordR(), journey.getStatus(),
                active, completed
        );
    }

    private MapDtos.QuestDto toQuestDto(Quest quest) {
        List<MapDtos.TrialDto> trials = quest.getTrials().stream()
                .map(trial -> new MapDtos.TrialDto(trial.getId(), trial.getTitle(), trial.isDone()))
                .toList();

        Quest prerequisite = quest.getPrerequisite();
        String sealedReason = prerequisite != null
                && prerequisite.getStatus() != QuestStatus.FULFILLED
                ? "Finish \"" + prerequisite.getTitle() + "\" first"
                : null;

        return new MapDtos.QuestDto(
                quest.getId(),
                quest.getJourney().getId(),
                quest.getTitle(),
                quest.getFlavor(),
                quest.getDescription(),
                quest.getIcon(),
                quest.getXp(),
                quest.getPeril(),
                quest.getStatus().name().toLowerCase(Locale.ROOT),
                quest.getCategory(),
                quest.getStartedAt(),
                quest.getCompletedAt(),
                quest.getDurationMinutes(),
                trials,
                quest.getDeadline(),
                quest.isBoss(),
                null,
                sealedReason,
                prerequisite == null ? null : prerequisite.getId()
        );
    }

    @Transactional
    public void completeQuest(Long userId, Long questId) {
        Quest quest = questRepository.findByIdAndJourneyUserId(questId, userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Quest not found"));
        questCompletionService.complete(userId, quest);
    }

    private int[] findNextFreeHex(Long userId) {
        List<Journey> existing = journeyRepository.findByUserId(userId);
        if (existing.isEmpty()) {
            return new int[]{0, 0};
        }

        Set<String> occupied = new HashSet<>();
        for (Journey j : existing) {
            occupied.add(j.getCoordQ() + "," + j.getCoordR());
        }

        int[] best = null;
        int bestDist = Integer.MAX_VALUE;
        for (Journey j : existing) {
            for (int[] dir : HEX_DIRECTIONS) {
                int nq = j.getCoordQ() + dir[0];
                int nr = j.getCoordR() + dir[1];
                if (!occupied.contains(nq + "," + nr)) {
                    int dist = Math.max(Math.abs(nq), Math.max(Math.abs(nr), Math.abs(nq + nr)));
                    if (dist < bestDist) {
                        bestDist = dist;
                        best = new int[]{nq, nr};
                    }
                }
            }
        }
        return best;
    }

    private MapDtos.HexTileDto toHexTileDto(Journey j) {
        int total = j.getQuests().size();
        int done = (int) j.getQuests().stream().filter(q -> q.getStatus() == QuestStatus.FULFILLED).count();
        return new MapDtos.HexTileDto(
                j.getId(), j.getTitle(), j.getTileType(),
                j.getCoordQ(), j.getCoordR(), j.getStatus(), total, done
        );
    }
}