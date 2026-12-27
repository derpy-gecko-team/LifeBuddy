package com.derpygecko.lifebuddy.bazaar;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface WareRepository extends JpaRepository<Ware, String> {
    List<Ware> findAllByOrderBySortOrderAsc();
}