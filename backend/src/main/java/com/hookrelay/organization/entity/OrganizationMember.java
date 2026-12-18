package com.hookrelay.organization.entity;

import com.hookrelay.identity.entity.User;
import jakarta.persistence.*;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "organization_members")
public class OrganizationMember {

    @EmbeddedId
    private OrganizationMemberId id;

    @MapsId("organizationId")
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(
            name = "organization_id",
            nullable = false,
            foreignKey = @ForeignKey(name = "fk_org_members_organization")
    )
    private Organization organization;

    @MapsId("userId")
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(
            name = "user_id",
            nullable = false,
            foreignKey = @ForeignKey(name = "fk_org_members_user")
    )
    private User user;

    @Enumerated(EnumType.STRING)
    @Column(name = "role", nullable = false, length = 20)
    private OrganizationMemberRole role = OrganizationMemberRole.MEMBER;

    @Column(name = "joined_at", nullable = false, updatable = false)
    private Instant joinedAt;

    protected OrganizationMember() {
        // Required by JPA
    }

    public OrganizationMember(
            Organization organization,
            User user,
            OrganizationMemberRole role
    ) {
        this.organization = organization;
        this.user = user;

        UUID organizationId = organization.getId();
        UUID userId = user.getId();

        this.id = new OrganizationMemberId(
                organizationId,
                userId
        );

        this.role = role;
    }

    @PrePersist
    protected void onCreate() {
        this.joinedAt = Instant.now();
    }

    public OrganizationMemberId getId() {
        return id;
    }

    public Organization getOrganization() {
        return organization;
    }

    public User getUser() {
        return user;
    }

    public OrganizationMemberRole getRole() {
        return role;
    }

    public Instant getJoinedAt() {
        return joinedAt;
    }

    public void changeRole(OrganizationMemberRole role) {
        this.role = role;
    }

    public UUID getOrganizationId() {
        return id.getOrganizationId();
    }

    public UUID getUserId() {
        return id.getUserId();
    }
}