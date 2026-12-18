package com.hookrelay.application.repository;

import com.hookrelay.application.entity.Application;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ApplicationRepository
        extends JpaRepository<Application, UUID> {

    List<Application> findAllByOrganization_Id(UUID organizationId);

    Optional<Application> findByIdAndOrganization_Id(
            UUID applicationId,
            UUID organizationId
    );

    boolean existsByOrganization_IdAndName(
            UUID organizationId,
            String name
    );
}