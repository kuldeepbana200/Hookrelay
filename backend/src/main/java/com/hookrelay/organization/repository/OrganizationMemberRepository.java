package com.hookrelay.organization.repository;

import com.hookrelay.organization.entity.OrganizationMember;
import com.hookrelay.organization.entity.OrganizationMemberId;
import com.hookrelay.organization.entity.OrganizationMemberRole;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface OrganizationMemberRepository
        extends JpaRepository<OrganizationMember, OrganizationMemberId> {

    List<OrganizationMember> findAllById_OrganizationId(UUID organizationId);

    List<OrganizationMember> findAllById_UserId(UUID userId);

    boolean existsById_OrganizationIdAndId_UserId(
            UUID organizationId,
            UUID userId
    );

    Optional<OrganizationMember> findById_OrganizationIdAndId_UserId(
            UUID organizationId,
            UUID userId
    );

    @Query("""
            SELECT member.role
            FROM OrganizationMember member
            WHERE member.id.organizationId = :organizationId
              AND member.id.userId = :userId
            """)
    Optional<OrganizationMemberRole> findRole(
            @Param("organizationId") UUID organizationId,
            @Param("userId") UUID userId
    );
}