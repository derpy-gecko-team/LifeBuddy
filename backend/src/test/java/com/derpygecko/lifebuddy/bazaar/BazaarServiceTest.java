package com.derpygecko.lifebuddy.bazaar;

import com.derpygecko.lifebuddy.bazaar.dto.BazaarDTO;
import com.derpygecko.lifebuddy.bazaar.dto.WareDTO;
import com.derpygecko.lifebuddy.user.User;
import com.derpygecko.lifebuddy.user.UserService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.mockito.ArgumentMatchers.any;

class BazaarServiceTest {

    private final UserService userService = mock(UserService.class);
    private final WareRepository wares = mock(WareRepository.class);
    private final UserWareRepository userWares = mock(UserWareRepository.class);
    private final BazaarService service = new BazaarService(userService, wares, userWares);

    private final User user = new User();

    @BeforeEach
    void setUp() {
        user.setId(1L);
        when(userService.findById(1L)).thenReturn(Optional.of(user));
    }

    static Ware ware(String id, int price, String currency, String slot, String dyes) {
        Ware ware = new Ware();
        ware.setId(id);
        ware.setName(id);
        ware.setCategory("avatar");
        ware.setRarity("common");
        ware.setPrice(price);
        ware.setCurrency(currency);
        ware.setSlot(slot);
        ware.setDyes(dyes);
        return ware;
    }

    @Test
    void newHeroGetsTheOldWizardOwnedAndWorn() {
        service.getBazaar(1L);

        ArgumentCaptor<UserWare> saved = ArgumentCaptor.forClass(UserWare.class);
        verify(userWares).save(saved.capture());
        assertThat(saved.getValue().getWareId()).isEqualTo(BazaarService.STARTER_WARE);
        assertThat(saved.getValue().isOwned()).isTrue();
        assertThat(saved.getValue().isWorn()).isTrue();
    }

    @Test
    void heroWhoHasTheOldWizardDoesNotGetItAgain() {
        when(userWares.findByUserIdAndWareId(1L, BazaarService.STARTER_WARE))
                .thenReturn(Optional.of(new UserWare(1L, BazaarService.STARTER_WARE)));

        service.getBazaar(1L);

        verify(userWares, never()).save(any());
    }

    @Test
    void showsPurseFeaturedWareAndWhatTheHeroOwns() {
        user.setCoins(500);
        user.setMoonstones(7);
        Ware owl = ware("moon-owl", 2400, "gold", "creature", null);
        owl.setFeatured(true);
        owl.setLimited(true);
        Ware hat = ware("wizards-hat", 450, "gold", "head", "indigo,brick");
        UserWare ownedHat = new UserWare(1L, "wizards-hat");
        ownedHat.setOwned(true);
        ownedHat.setDye("brick");
        when(wares.findAllByOrderBySortOrderAsc()).thenReturn(List.of(owl, hat));
        when(userWares.findByUserId(1L)).thenReturn(List.of(ownedHat));

        BazaarDTO result = service.getBazaar(1L);

        assertThat(result.purse().gold()).isEqualTo(500);
        assertThat(result.purse().moonstones()).isEqualTo(7);
        assertThat(result.featuredId()).isEqualTo("moon-owl");
        assertThat(result.wares()).extracting(WareDTO::id).containsExactly("moon-owl", "wizards-hat");
        assertThat(result.wares().get(0).leavesAt()).isNotNull();
        assertThat(result.wares().get(0).owned()).isFalse();
        assertThat(result.wares().get(1).owned()).isTrue();
        assertThat(result.wares().get(1).dye()).isEqualTo("brick");
        assertThat(result.wares().get(1).dyes()).containsExactly("indigo", "brick");
    }

    private UserWare stubbed(String wareId) {
        UserWare entry = new UserWare(1L, wareId);
        when(userWares.findByUserIdAndWareId(1L, wareId)).thenReturn(Optional.of(entry));
        return entry;
    }

    @Test
    void buyingTakesTheGoldAndUsesTheFirstDye() {
        user.setCoins(500);
        when(wares.findById("wizards-hat")).thenReturn(Optional.of(ware("wizards-hat", 450, "gold", "head", "indigo,brick")));
        UserWare entry = stubbed("wizards-hat");

        service.buy(1L, "wizards-hat", null);

        assertThat(user.getCoins()).isEqualTo(50);
        assertThat(entry.isOwned()).isTrue();
        assertThat(entry.getDye()).isEqualTo("indigo");
    }

    @Test
    void buyingWithMoonstonesTakesMoonstones() {
        user.setCoins(5000);
        user.setMoonstones(40);
        when(wares.findById("dragon-egg")).thenReturn(Optional.of(ware("dragon-egg", 35, "moonstones", "creature", null)));
        stubbed("dragon-egg");

        service.buy(1L, "dragon-egg", null);

        assertThat(user.getMoonstones()).isEqualTo(5);
        assertThat(user.getCoins()).isEqualTo(5000);
    }

    @Test
    void cannotBuyWhatTheHeroCannotAfford() {
        user.setCoins(100);
        when(wares.findById("wizards-hat")).thenReturn(Optional.of(ware("wizards-hat", 450, "gold", "head", null)));
        stubbed("wizards-hat");

        assertThatThrownBy(() -> service.buy(1L, "wizards-hat", null))
                .hasMessageContaining("You are 350 gold short for this one.");
        assertThat(user.getCoins()).isEqualTo(100);
    }

    @Test
    void cannotBuyTwice() {
        user.setCoins(1000);
        when(wares.findById("wizards-hat")).thenReturn(Optional.of(ware("wizards-hat", 450, "gold", "head", null)));
        stubbed("wizards-hat").setOwned(true);

        assertThatThrownBy(() -> service.buy(1L, "wizards-hat", null))
                .hasMessageContaining("is already in your chest.");
    }

    @Test
    void wearingTakesOffWhateverElseIsInThatSlot() {
        Ware hat = ware("wizards-hat", 450, "gold", "head", null);
        Ware helm = ware("ironclad-helm", 180, "gold", "head", null);
        when(wares.findById("wizards-hat")).thenReturn(Optional.of(hat));
        when(wares.findAllByOrderBySortOrderAsc()).thenReturn(List.of(hat, helm));
        UserWare hatEntry = stubbed("wizards-hat");
        hatEntry.setOwned(true);
        UserWare helmEntry = new UserWare(1L, "ironclad-helm");
        helmEntry.setOwned(true);
        helmEntry.setWorn(true);
        when(userWares.findByUserId(1L)).thenReturn(List.of(hatEntry, helmEntry));

        service.setWorn(1L, "wizards-hat", true);

        assertThat(hatEntry.isWorn()).isTrue();
        assertThat(helmEntry.isWorn()).isFalse();
    }

    @Test
    void cannotWearWhatTheHeroDoesNotOwn() {
        when(wares.findById("wizards-hat")).thenReturn(Optional.of(ware("wizards-hat", 450, "gold", "head", null)));
        stubbed("wizards-hat");

        assertThatThrownBy(() -> service.setWorn(1L, "wizards-hat", true))
                .hasMessageContaining("before putting it on.");
    }

    @Test
    void wishlistWorksForWaresTheHeroDoesNotOwn() {
        when(wares.findById("moon-owl")).thenReturn(Optional.of(ware("moon-owl", 2400, "gold", "creature", null)));
        UserWare entry = stubbed("moon-owl");

        service.setWishlisted(1L, "moon-owl", true);

        assertThat(entry.isWishlisted()).isTrue();
        assertThat(entry.isOwned()).isFalse();
    }
}