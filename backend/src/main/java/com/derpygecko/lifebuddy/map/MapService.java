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
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.*;

@Service
@RequiredArgsConstructor
public class MapService implements QuestGateway {

    private static final int[][] HEX_DIRECTIONS = {
            {1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, -1}, {-1, 1}
    };

    private static final List<String> DEFAULT_TILE_TYPES = List.of(
            "FOREST", "LIBRARY", "GYM", "MOUNTAIN", "GARDEN"
    );

    private final JourneyRepository journeyRepository;
    private final QuestRepository questRepository;
    private final UserRepository userRepository;

    @Override
    public List<ActiveQuest> activeQuests(Long userId) {
        return questRepository.findByJourneyUserIdAndStatus(userId, "ACTIVE").stream()
                .map(q -> new ActiveQuest(q.getId(), q.getTitle()))
                .toList();
    }

    @Override
    public List<ActiveJourney> activeJourneys(Long userId) {
        return journeyRepository.findByUserId(userId).stream()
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
                .orElseThrow(() -> new IllegalArgumentException("User not found"));

        List<QuestSummary> updatedQuests = new ArrayList<>();

        // 1. Marchează quest-urile completate (doar dacă aparțin userului)
        if (aiResult.questsCompletedIds() != null) {
            for (Long completedId : aiResult.questsCompletedIds()) {
                questRepository.findById(completedId)
                        .filter(q -> q.getJourney().getUser().getId().equals(userId))
                        .ifPresent(q -> {
                            q.setStatus("COMPLETED");
                            q.setCompletedAt(Instant.now());
                            Quest saved = questRepository.save(q);
                            updatedQuests.add(new QuestSummary(saved.getId(), saved.getTitle(), saved.getStatus()));
                        });
            }
        }

        // 2. Creează un Journey nou sau adaugă quest-uri la unul existent (al userului)
        Journey affectedJourney = null;
        boolean isNewJourney = false;

        if (aiResult.targetJourneyId() != null) {
            affectedJourney = journeyRepository.findById(aiResult.targetJourneyId())
                    .filter(j -> j.getUser().getId().equals(userId))
                    .orElse(null);
        } else if (aiResult.journeyTitle() != null && !aiResult.journeyTitle().isBlank()) {
            int[] coords = findNextFreeHex(userId);
            affectedJourney = new Journey();
            affectedJourney.setUser(user);
            affectedJourney.setTitle(aiResult.journeyTitle());
            affectedJourney.setTileType(aiResult.selectedTileType() != null ? aiResult.selectedTileType() : "GENERAL");
            affectedJourney.setCoordQ(coords[0]);
            affectedJourney.setCoordR(coords[1]);
            affectedJourney = journeyRepository.save(affectedJourney);
            isNewJourney = true;
        }

        if (affectedJourney != null && aiResult.questsToCreate() != null) {
            for (QuestToCreate qtc : aiResult.questsToCreate()) {
                Quest quest = new Quest();
                quest.setJourney(affectedJourney);
                quest.setTitle(qtc.title());
                quest.setCategory(qtc.category());
                Quest saved = questRepository.save(quest);
                updatedQuests.add(new QuestSummary(saved.getId(), saved.getTitle(), saved.getStatus()));
            }
        }

        MapTileSummary newMapTile = isNewJourney
                ? new MapTileSummary(
                affectedJourney.getId(),
                affectedJourney.getTileType(),
                affectedJourney.getCoordQ(),
                affectedJourney.getCoordR(),
                0
        )
                : null;

        return new AppliedChanges(updatedQuests, newMapTile);
    }

    public List<MapDtos.HexTileDto> getUserMap(Long userId) {
        return journeyRepository.findByUserId(userId).stream()
                .map(this::toHexTileDto)
                .toList();
    }

    public MapDtos.JourneyDetailDto getJourneyDetails(Long journeyId) {
        Journey journey = journeyRepository.findById(journeyId)
                .orElseThrow(() -> new IllegalArgumentException("Journey not found"));

        List<MapDtos.QuestDto> active = new ArrayList<>();
        List<MapDtos.QuestDto> completed = new ArrayList<>();

        for (Quest q : journey.getQuests()) {
            MapDtos.QuestDto dto = new MapDtos.QuestDto(
                    q.getId(), q.getTitle(), q.getCategory(), q.getStatus(),
                    q.getStartedAt(), q.getCompletedAt(), q.getDurationMinutes()
            );
            if ("COMPLETED".equals(q.getStatus())) {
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

    @Transactional
    public void completeQuest(Long questId) {
        Quest quest = questRepository.findById(questId)
                .orElseThrow(() -> new IllegalArgumentException("Quest not found"));
        quest.setStatus("COMPLETED");
        quest.setCompletedAt(Instant.now());
        questRepository.save(quest);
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
        int done = (int) j.getQuests().stream().filter(q -> "COMPLETED".equals(q.getStatus())).count();
        return new MapDtos.HexTileDto(
                j.getId(), j.getTitle(), j.getTileType(),
                j.getCoordQ(), j.getCoordR(), j.getStatus(), total, done
        );
    }
}