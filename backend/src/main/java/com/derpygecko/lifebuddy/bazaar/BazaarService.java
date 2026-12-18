package com.derpygecko.lifebuddy.bazaar;

import com.derpygecko.lifebuddy.bazaar.dto.BazaarDTO;
import com.derpygecko.lifebuddy.bazaar.dto.PriceDTO;
import com.derpygecko.lifebuddy.bazaar.dto.PurseDTO;
import com.derpygecko.lifebuddy.bazaar.dto.WareDTO;
import com.derpygecko.lifebuddy.user.User;
import com.derpygecko.lifebuddy.user.UserService;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
@Transactional
public class BazaarService {

    static final String STARTER_WARE = "old-wizard";
    private static final ZoneId BAZAAR_ZONE = ZoneId.of("Europe/Bucharest");

    private final UserService userService;
    private final WareRepository wareRepository;
    private final UserWareRepository userWareRepository;

    public BazaarService(UserService userService,
                         WareRepository wareRepository,
                         UserWareRepository userWareRepository) {
        this.userService = userService;
        this.wareRepository = wareRepository;
        this.userWareRepository = userWareRepository;
    }

    public BazaarDTO getBazaar(Long userId) {
        User user = loadUser(userId);
        return toDto(user);
    }

    public BazaarDTO buy(Long userId, String wareId, String dye) {
        User user = loadUser(userId);
        Ware ware = findWare(wareId);
        UserWare entry = entryFor(userId, wareId);

        if (entry.isOwned()) {
            throw conflict(ware.getName() + " is already in your chest.");
        }
        List<String> dyes = ware.dyeList();
        if (dye != null && !dyes.contains(dye)) {
            throw conflict(ware.getName() + " does not come in that dye.");
        }

        boolean moonstones = "moonstones".equals(ware.getCurrency());
        int have = moonstones ? user.getMoonstones() : user.getCoins();
        if (have < ware.getPrice()) {
            throw conflict("You are " + (ware.getPrice() - have) + " " + ware.getCurrency() + " short for this one.");
        }
        if (moonstones) {
            user.setMoonstones(have - ware.getPrice());
        } else {
            user.setCoins(have - ware.getPrice());
        }

        entry.setOwned(true);
        entry.setDye(dye != null ? dye : dyes.isEmpty() ? null : dyes.get(0));
        userWareRepository.save(entry);
        return toDto(user);
    }

    public BazaarDTO setWorn(Long userId, String wareId, boolean worn) {
        User user = loadUser(userId);
        Ware ware = findWare(wareId);
        UserWare entry = userWareRepository.findByUserIdAndWareId(userId, wareId)
                .filter(UserWare::isOwned)
                .orElseThrow(() -> conflict("Buy " + ware.getName() + " before putting it on."));
        if (!ware.isWearable()) {
            throw conflict(ware.getName() + " is kept in your chest, not worn.");
        }

        if (worn) {
            // Only one ware per slot: take off whatever else is worn there.
            Set<String> sameSlot = wareRepository.findAllByOrderBySortOrderAsc().stream()
                    .filter(w -> ware.getSlot().equals(w.getSlot()) && !w.getId().equals(wareId))
                    .map(Ware::getId)
                    .collect(Collectors.toSet());
            for (UserWare other : userWareRepository.findByUserId(userId)) {
                if (other.isWorn() && sameSlot.contains(other.getWareId())) {
                    other.setWorn(false);
                }
            }
        }
        entry.setWorn(worn);
        return toDto(user);
    }

    public BazaarDTO setWishlisted(Long userId, String wareId, boolean wishlisted) {
        User user = loadUser(userId);
        findWare(wareId);
        UserWare entry = entryFor(userId, wareId);
        entry.setWishlisted(wishlisted);
        userWareRepository.save(entry);
        return toDto(user);
    }

    private Ware findWare(String wareId) {
        return wareRepository.findById(wareId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
                        "That ware is no longer on the stall."));
    }

    private UserWare entryFor(Long userId, String wareId) {
        return userWareRepository.findByUserIdAndWareId(userId, wareId)
                .orElseGet(() -> new UserWare(userId, wareId));
    }

    private static ResponseStatusException conflict(String message) {
        return new ResponseStatusException(HttpStatus.CONFLICT, message);
    }

    /** Loads the user and makes sure they own and wear the Old Wizard, as every new hero does. */
    private User loadUser(Long userId) {
        User user = userService.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "User not found"));
        if (userWareRepository.findByUserIdAndWareId(userId, STARTER_WARE).isEmpty()) {
            UserWare starter = new UserWare(userId, STARTER_WARE);
            starter.setOwned(true);
            starter.setWorn(true);
            userWareRepository.save(starter);
        }
        return user;
    }

    private BazaarDTO toDto(User user) {
        Map<String, UserWare> mine = userWareRepository.findByUserId(user.getId()).stream()
                .collect(Collectors.toMap(UserWare::getWareId, Function.identity()));
        Map<String, Long> sold = userWareRepository.countOwners().stream()
                .collect(Collectors.toMap(UserWareRepository.OwnerCount::getWareId,
                        UserWareRepository.OwnerCount::getOwners));
        Instant endOfToday = LocalDate.now(BAZAAR_ZONE).plusDays(1).atStartOfDay(BAZAAR_ZONE).toInstant();

        String featuredId = null;
        List<WareDTO> wares = new ArrayList<>();
        for (Ware ware : wareRepository.findAllByOrderBySortOrderAsc()) {
            if (ware.isFeatured() && featuredId == null) {
                featuredId = ware.getId();
            }
            UserWare entry = mine.get(ware.getId());
            wares.add(new WareDTO(
                    ware.getId(),
                    ware.getName(),
                    ware.getCategory(),
                    ware.getRarity(),
                    new PriceDTO(ware.getPrice(), ware.getCurrency()),
                    ware.getSlot(),
                    ware.dyeList(),
                    entry == null ? null : entry.getDye(),
                    sold.getOrDefault(ware.getId(), 0L),
                    entry != null && entry.isOwned(),
                    entry != null && entry.isWorn(),
                    entry != null && entry.isWishlisted(),
                    ware.isLimited() ? endOfToday : null));
        }

        return new BazaarDTO(new PurseDTO(user.getCoins(), user.getMoonstones()), wares, featuredId);
    }
}