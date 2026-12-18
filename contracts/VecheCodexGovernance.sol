// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.26;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

interface IVecheMembership {
    function isMember(address account) external view returns (bool);
    function guildVerified(address account, uint64 guildId) external view returns (bool);
}

/**
 * @title VecheCodexGovernance
 * @notice Голосование в VECHECODEX DAO: 1 голос на гильдию + делегирование.
 * @dev Контракт предполагает, что каждый участник уже подтвердил нужные
 *      гильдии в контракте Membership через ZK-доказательства.
 */
contract VecheCodexGovernance is Ownable {
    IVecheMembership public immutable membership;

    // ─── Делегирование (гильдия => делегатор => делегат) ─────────────
    mapping(uint64 => mapping(address => address)) public delegation;
    // ─── Количество голосов, делегированных адресу в гильдии ────────
    mapping(uint64 => mapping(address => uint256)) public delegatedIn;

    // ─── Голосование (proposalId => guildId => voter => voted) ───────
    mapping(uint256 => mapping(uint64 => mapping(address => bool))) public hasVoted;
    mapping(uint256 => mapping(uint64 => uint256)) public votesFor;
    mapping(uint256 => mapping(uint64 => uint256)) public votesAgainst;

    // ─── События ─────────────────────────────────────────────────────
    event Delegated(uint64 indexed guildId, address indexed delegator, address indexed delegatee);
    event Undelegated(uint64 indexed guildId, address indexed delegator, address indexed delegatee);
    event Voted(
        uint256 indexed proposalId,
        uint64 indexed guildId,
        address indexed voter,
        bool support,
        uint256 weight
    );

    constructor(address _membership, address initialOwner) Ownable(initialOwner) {
        require(_membership != address(0), "Invalid membership address");
        membership = IVecheMembership(_membership);
    }

    /**
     * @notice Делегировать свой голос в конкретной гильдии.
     * @dev Делегировать можно только если у вас нет входящих делегаций
     *      (иначе вы обязаны голосовать сами, чтобы не потерять чужие голоса).
     * @param guildId ID гильдии.
     * @param to Адрес делегата (должен быть участником с подтверждённой гильдией).
     */
    function delegate(uint64 guildId, address to) external {
        require(membership.isMember(msg.sender), "Governance: not a member");
        require(membership.isMember(to), "Governance: delegate not a member");
        require(membership.guildVerified(to, guildId), "Governance: delegate lacks guild");
        require(to != msg.sender, "Governance: cannot self-delegate");
        require(delegation[guildId][msg.sender] == address(0), "Governance: already delegated");
        require(delegatedIn[guildId][msg.sender] == 0, "Governance: you have incoming delegations");

        delegation[guildId][msg.sender] = to;
        delegatedIn[guildId][to] += 1;
        emit Delegated(guildId, msg.sender, to);
    }

    /**
     * @notice Отозвать делегирование до голосования.
     * @param guildId ID гильдии.
     */
    function undelegate(uint64 guildId) external {
        address to = delegation[guildId][msg.sender];
        require(to != address(0), "Governance: not delegated");

        delegation[guildId][msg.sender] = address(0);
        delegatedIn[guildId][to] -= 1;
        emit Undelegated(guildId, msg.sender, to);
    }

    /**
     * @notice Голосование в рамках одной гильдии.
     * @dev Вес = 1 (собственный голос) + delegatedIn (входящие делегации).
     *      Участник, делегировавший свой голос, голосовать не может.
     * @param proposalId ID предложения.
     * @param guildId ID гильдии.
     * @param support true — «за», false — «против».
     */
    function vote(uint256 proposalId, uint64 guildId, bool support) external {
        require(membership.isMember(msg.sender), "Governance: not a member");
        require(membership.guildVerified(msg.sender, guildId), "Governance: guild not verified");
        require(delegation[guildId][msg.sender] == address(0), "Governance: you delegated your vote");
        require(!hasVoted[proposalId][guildId][msg.sender], "Governance: already voted");

        uint256 weight = 1 + delegatedIn[guildId][msg.sender];

        hasVoted[proposalId][guildId][msg.sender] = true;
        if (support) {
            votesFor[proposalId][guildId] += weight;
        } else {
            votesAgainst[proposalId][guildId] += weight;
        }

        emit Voted(proposalId, guildId, msg.sender, support, weight);
    }

    /**
     * @notice Проверка, может ли участник выйти из Membership без потери делегаций.
     * @dev Вызывается извне (например, из Membership.exit()) или вручную.
     */
    function canExit(address member) external view returns (bool) {
        // Проверяем, есть ли у участника входящие делегации хотя бы в одной гильдии
        for (uint64 guildId = 1; guildId <= 5; guildId++) {
            if (delegatedIn[guildId][member] > 0) {
                return false;
            }
        }
        return true;
    }
}