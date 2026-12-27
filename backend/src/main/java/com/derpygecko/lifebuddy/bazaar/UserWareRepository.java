package com.derpygecko.lifebuddy.bazaar;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;
import java.util.Optional;

public interface UserWareRepository extends JpaRepository<UserWare, Long> {

    List<UserWare> findByUserId(Long userId);

    Optional<UserWare> findByUserIdAndWareId(Long userId, String wareId);

    /** How many users own each ware, shown as "sold" on the stall. */
    @Query("select uw.wareId as wareId, count(uw) as owners from UserWare uw where uw.owned = true group by uw.wareId")
    List<OwnerCount> countOwners();

    interface OwnerCount {
        String getWareId();

        long getOwners();
    }
}