// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.26;

import {PrimitiveTypeUtils} from "@iden3/contracts/lib/PrimitiveTypeUtils.sol";
import {GenesisUtils} from "@iden3/contracts/lib/GenesisUtils.sol";
import {EmbeddedZKPVerifier} from "@iden3/contracts/verifiers/EmbeddedZKPVerifier.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {ICircuitValidator} from "@iden3/contracts/interfaces/ICircuitValidator.sol";

/**
 * @title VecheCodexMembership
 * @notice Вступление в экосистему VECHECODEX DAO с ZK-верификацией гильдий,
 *         залогом ($5) и членским взносом ($5). Газ оплачивает участник.
 * @dev Наследует EmbeddedZKPVerifier, который уже даёт OwnableUpgradeable.
 *      Поэтому Ownable отдельно НЕ наследуется — иначе конфликт версий OZ.
 */
contract VecheCodexMembership is EmbeddedZKPVerifier, ReentrancyGuard {
    // ─── ID запросов для каждой гильдии ───────────────────────────────
    uint64 public constant ADULT_REQUEST_ID        = 1;
    uint64 public constant TERRITORIAL_REQUEST_ID  = 2;
    uint64 public constant PROFESSIONAL_REQUEST_ID = 3;
    uint64 public constant CORPORATE_REQUEST_ID    = 4;
    uint64 public constant THEMATIC_REQUEST_ID     = 5;

    // ─── Финансовые константы (в долларах, 8 знаков после запятой) ───
    uint256 public constant MEMBERSHIP_FEE_USD = 5e8; // $5
    uint256 public constant DEPOSIT_USD        = 5e8; // $5

    // ─── Chainlink ETH/USD Price Feed ────────────────────────────────
    AggregatorV3Interface public immutable priceFeed;

    // ─── Казна DAO ───────────────────────────────────────────────────
    address public treasury;

    // ─── Состояние участников ────────────────────────────────────────
    mapping(address => bool) public isMember;
    mapping(address => uint256) public depositEth;
    mapping(address => mapping(uint64 => bool)) public guildVerified;

    // ─── События ─────────────────────────────────────────────────────
    event MemberJoined(address indexed member, uint256 feeEth, uint256 depositEth);
    event GuildVerified(address indexed member, uint64 guildId);
    event MemberExited(address indexed member, uint256 depositRefunded);
    event TreasuryUpdated(address indexed oldTreasury, address indexed newTreasury);

    constructor(
        address _priceFeed,
        address _treasury,
        address initialOwner
    ) {
        require(_priceFeed != address(0), "Invalid price feed");
        require(_treasury != address(0), "Invalid treasury");
        require(initialOwner != address(0), "Invalid owner");

        priceFeed = AggregatorV3Interface(_priceFeed);
        treasury  = _treasury;

        // EmbeddedZKPVerifier инициализирует OwnableUpgradeable на msg.sender
        // (деплойера). Переназначаем владельца на initialOwner.
        _transferOwnership(initialOwner);
    }

    // ─── Администрирование ──────────────────────────────────────────

    function setTreasury(address _newTreasury) external onlyOwner {
        require(_newTreasury != address(0), "Invalid treasury");
        emit TreasuryUpdated(treasury, _newTreasury);
        treasury = _newTreasury;
    }

    // ─── Членство ───────────────────────────────────────────────────

    function join(uint64 firstGuildRequestId) external payable nonReentrant {
        require(!isMember[msg.sender], "Membership: already a member");
        require(
            getProofStatus(msg.sender, firstGuildRequestId).isVerified,
            "Membership: ZK proof for this guild is not valid"
        );

        uint256 requiredEth = _usdToEth(MEMBERSHIP_FEE_USD + DEPOSIT_USD);
        require(msg.value >= requiredEth, "Membership: insufficient ETH sent");

        isMember[msg.sender] = true;
        guildVerified[msg.sender][firstGuildRequestId] = true;

        uint256 depositPart = _usdToEth(DEPOSIT_USD);
        depositEth[msg.sender] = depositPart;
        uint256 feePart = msg.value - depositPart;

        (bool ok, ) = treasury.call{value: feePart}("");
        require(ok, "Membership: fee transfer failed");

        emit MemberJoined(msg.sender, feePart, depositPart);
        emit GuildVerified(msg.sender, firstGuildRequestId);
    }

    function verifyGuild(uint64 guildRequestId) external {
        require(isMember[msg.sender], "Membership: not a member");
        require(
            getProofStatus(msg.sender, guildRequestId).isVerified,
            "Membership: ZK proof for this guild is not valid"
        );
        require(!guildVerified[msg.sender][guildRequestId], "Guild already verified");

        guildVerified[msg.sender][guildRequestId] = true;
        emit GuildVerified(msg.sender, guildRequestId);
    }

    function exit() external nonReentrant {
        require(isMember[msg.sender], "Membership: not a member");
        uint256 amount = depositEth[msg.sender];
        require(amount > 0, "Membership: no deposit to refund");

        isMember[msg.sender] = false;
        depositEth[msg.sender] = 0;

        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "Membership: refund failed");

        emit MemberExited(msg.sender, amount);
    }

    // ─── Утилиты ────────────────────────────────────────────────────

    function _usdToEth(uint256 usdAmount8) internal view returns (uint256) {
        (, int256 price, , , ) = priceFeed.latestRoundData();
        require(price > 0, "Membership: invalid ETH price");
        return (usdAmount8 * 1e18) / uint256(price);
    }

    // ─── Хуки Polygon ID ─────────────────────────────────────────────

    function _beforeProofSubmit(
        uint64,
        uint256[] memory inputs,
        ICircuitValidator validator
    ) internal view override { // <-- ДОБАВЛЕНО СЛОВО view
        address addr = PrimitiveTypeUtils.uint256ToAddress(
            inputs[validator.inputIndexOf("challenge")]
        );
        require(msg.sender == addr, "Membership: address in proof mismatch");
    }

    function _afterProofSubmit(
        uint64 requestId,
        uint256[] memory,
        ICircuitValidator
    ) internal override {
        if (isMember[msg.sender]) {
            guildVerified[msg.sender][requestId] = true;
            emit GuildVerified(msg.sender, requestId);
        }
    }
}