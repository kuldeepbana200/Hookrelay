package com.hookrelay.application.repository;

import com.hookrelay.application.entity.ApiKey;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ApiKeyRepository
        extends JpaRepository<ApiKey, UUID> {

    Optional<ApiKey> findByKeyHash(String keyHash);

    List<ApiKey> findAllByApplication_Id(UUID applicationId);

    Optional<ApiKey> findByIdAndApplication_Id(
            UUID apiKeyId,
            UUID applicationId
    );

    List<ApiKey> findAllByKeyPrefix(String keyPrefix);
}