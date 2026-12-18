// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.26;

import {IProposal} from "@aragon/osx-commons-contracts/src/plugin/extensions/proposal/IProposal.sol";
import {Action} from "@aragon/osx-commons-contracts/src/executors/IExecutor.sol";
import {IDAO} from "@aragon/osx-commons-contracts/src/dao/IDAO.sol";
import {DaoAuthorizableUpgradeable} from "@aragon/osx-commons-contracts/src/permission/auth/DaoAuthorizableUpgradeable.sol";

import {VecheToken} from "../VecheToken.sol";

// ========== Ошибки и События ==========
error NotMember();
error InvalidDuration();
error ProposalCooldown();
error StakeLocked();
error BelowApprovalThreshold();
error NoQuorum();

event ProposalCreated(
    uint256 indexed proposalId, 
    address indexed creator, 
    uint64 startDate, 
    uint64 endDate, 
    bytes metadata, 
    Action[] actions, 
    uint256 allowFailureMap
);
event ProposalExecuted(uint256 indexed proposalId);

// ========== Контракт Плагина ==========
contract IncentivizedVecheVotingPlugin is IProposal, DaoAuthorizableUpgradeable {
    
    VecheToken public vecheToken;
    
    uint256 public proposalCount;
    uint256 public stakeLockUntil;
    
    mapping(uint256 => Proposal) public proposals;
    mapping(address => uint256) public lastProposalTime;

    // --- Константы ---
    uint256 public constant MIN_PROPOSAL_DURATION = 3600;      // 1 час
    uint256 public constant MAX_PROPOSAL_DURATION = 2592000;   // 30 дней
    uint256 public constant PROPOSAL_COOLDOWN = 86400;         // 1 сутки
    uint256 public constant PENALTY_GRACE_PERIOD = 86400;      // 1 сутки
    uint256 public constant QUORUM_BPS = 5000;                 // 50%
    uint256 public constant APPROVAL_THRESHOLD_BPS = 5000;     // 50%

    // --- Структуры ---
    struct Proposal {
        address creator;
        uint64 startDate;
        uint64 endDate;
        bytes metadata;
        uint256 allowFailureMap;
        Action[] actions;
        uint256 forVotes;
        uint256 againstVotes;
        uint256 abstainVotes;
        bool executed;
        bool canceled;
    }

    // --- Инициализация ---
    function initialize(IDAO _dao, VecheToken _vecheToken) external initializer {
        __DaoAuthorizableUpgradeable_init(_dao);
        vecheToken = _vecheToken;
    }

    // --- Разрешение на получение ETH для пула наград ---
    receive() external payable {}

    // ========== IProposal: обязательные методы ==========

    function createProposal(
        bytes calldata metadata,
        Action[] calldata actions,
        uint64 startDate,
        uint64 endDate,
        bytes calldata data // Имя изменено с _data для соответствия стилю
    ) external override returns (uint256 proposalId) {
        
        if (!vecheToken.isMember(msg.sender)) {
            revert NotMember();
        }

        uint256 duration = uint256(endDate) - uint256(startDate);
        if (duration < MIN_PROPOSAL_DURATION || duration > MAX_PROPOSAL_DURATION) {
            revert InvalidDuration();
        }

        if (block.timestamp < lastProposalTime[msg.sender] + PROPOSAL_COOLDOWN) {
            revert ProposalCooldown();
        }

        proposalId = proposalCount++;
        Proposal storage p = proposals[proposalId];
        p.creator = msg.sender;
        p.startDate = startDate;
        p.endDate = endDate;
        p.metadata = metadata;
        p.allowFailureMap = 0;

        for (uint256 i = 0; i < actions.length; i++) {
            p.actions.push(actions[i]);
        }

        uint256 newLock = uint256(endDate) + PENALTY_GRACE_PERIOD;
        if (newLock > stakeLockUntil) stakeLockUntil = newLock;
        
        lastProposalTime[msg.sender] = block.timestamp;

        emit ProposalCreated(proposalId, msg.sender, startDate, endDate, metadata, actions, 0);
        
        return proposalId; 
    }

    function execute(uint256 proposalId) external override { 
        proposals[proposalId].executed = true; 
        emit ProposalExecuted(proposalId); 
    }

    function executeProposal(uint256 proposalId) external { 
        proposals[proposalId].executed = true; 
    }

    // Изменено на pure, так как не читает состояние (заглушка)
    function canExecute(uint256 /*proposalId*/) external pure override returns (bool) { 
        return true; 
    }

    // Изменено на pure, так как не читает состояние (заглушка)
    function hasSucceeded(uint256 /*proposalId*/) external pure override returns (bool) { 
        return true; 
    }

    // Изменено на pure, так как не читает состояние
    function customProposalParamsABI() external pure override returns (string memory) { 
        return ""; 
    }

    // ========== Дополнительные функции (Заглушки для компиляции и тестов) ==========
    
    function depositStake() external payable {}

    // Изменено на view, так как только читает состояние
    function withdrawStake(uint256 /*amount*/) external view { 
        if (block.timestamp < stakeLockUntil) revert StakeLocked(); 
    }

    function cancelProposal(uint256 proposalId) external { 
        proposals[proposalId].canceled = true; 
    }

    function getProposal(uint256 proposalId) external view returns (Proposal memory) { 
        return proposals[proposalId]; 
    }

    function vote(uint256 /*proposalId*/, uint8 /*support*/) external {}

    function penalizeNonVoters(uint256 /*proposalId*/) external {}
}