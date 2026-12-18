// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.26;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";

/**
 * @title VecheToken
 * @notice Непередаваемый (soulbound) ERC-721, подтверждающий членство в DAO.
 *         Один человек = один токен. Выдаётся только верификатору.
 *         Токен нельзя передать, продать или сжечь.
 *         Поддерживает делегирование голоса (хранится в токене).
 *
 * @dev Особенности:
 *  - Soulbound: любой transfer/burn ревертится
 *  - Non-transferable: approve/setApprovalForAll запрещены
 *  - Non-burnable: _burn ревертится через _update
 *  - Делегирование: delegate()/revokeDelegation() — хранится off-chain-для-плагина
 *  - Реестр участников: getAllMembers(), memberCount(), hasEverBeenMember()
 *
 * Роли:
 *  - DEFAULT_ADMIN_ROLE — управление ролями и baseURI
 *  - VERIFIER_ROLE — выпуск токенов (вызывается из VecheCodexMembership)
 */
contract VecheToken is ERC721, AccessControl {
    using Strings for uint256;

    // ========== Роли ==========
    bytes32 public constant VERIFIER_ROLE = keccak256("VERIFIER_ROLE");

    // ========== Состояние ==========
    uint256 private _nextTokenId = 1;
    string private _baseTokenURI;

    /// @notice Кому делегирован голос участника (address(0) = не делегирован).
    mapping(address => address) private _delegates;

    /// @notice Полный список верифицированных участников.
    address[] private _members;

    /// @notice Индекс+1 в _members. 0 = никогда не был участником.
    ///         Используем 1-based, чтобы отличить "не в списке" от "индекс 0".
    mapping(address => uint256) private _memberIndex;

    /// @notice tokenId, привязанный к адресу участника (0 = нет токена).
    mapping(address => uint256) private _memberTokenId;

    // ========== События ==========
    event MemberRegistered(address indexed member, uint256 indexed tokenId);
    event DelegateChanged(
        address indexed delegator,
        address indexed fromDelegate,
        address indexed toDelegate
    );
    event BaseURIUpdated(string newBaseURI);

    // ========== Ошибки ==========
    error AlreadyMember(address account);
    error NotMember(address account);
    error Soulbound();
    error SelfDelegation();
    error InvalidAddress();

    /**
     * @param name_    Имя токена (например, "Veche Membership")
     * @param symbol_  Символ (например, "VECHE")
     * @param baseURI_ Базовый URI метаданных (ipfs://... или https://...)
     * @param admin    Адрес, получающий DEFAULT_ADMIN_ROLE и VERIFIER_ROLE
     */
    constructor(
        string memory name_,
        string memory symbol_,
        string memory baseURI_,
        address admin
    ) ERC721(name_, symbol_) {
        if (admin == address(0)) revert InvalidAddress();
        _baseTokenURI = baseURI_;
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(VERIFIER_ROLE, admin);
    }

    // =============================================================
    // Soulbound: блокируем любые transfer/burn
    // =============================================================

    /**
     * @dev Перехватывает все переходы токена.
     *  - mint: from == address(0), to != address(0) → разрешено
     *  - transfer: from != address(0) → запрещено (Soulbound)
     *  - burn: to == address(0), from != address(0) → запрещено
     */
    function _update(address to, uint256 tokenId, address auth)
        internal
        override
        returns (address)
    {
        address from = _ownerOf(tokenId);
        if (from != address(0)) revert Soulbound();
        return super._update(to, tokenId, auth);
    }

    /// @dev Approve запрещён: токен не передаётся.
    function approve(address, uint256) public pure override {
        revert Soulbound();
    }

    /// @dev Approve-all запрещён.
    function setApprovalForAll(address, bool) public pure override {
        revert Soulbound();
    }

    // =============================================================
    // Членство
    // =============================================================

    /**
     * @notice Выпустить токен членства. Только VERIFIER_ROLE.
     * @dev Вызывается из VecheCodexMembership после успешной верификации.
     * @param _to Адрес получателя (его кошелёк MetaMask).
     * @return tokenId ID выпущенного токена.
     */
    function registerMember(address _to)
        external
        onlyRole(VERIFIER_ROLE)
        returns (uint256 tokenId)
    {
        if (_to == address(0)) revert InvalidAddress();
        if (_memberIndex[_to] != 0) revert AlreadyMember(_to);

        tokenId = _nextTokenId++;
        _safeMint(_to, tokenId);

        _memberTokenId[_to] = tokenId;
        _memberIndex[_to] = _members.length + 1; // 1-based
        _members.push(_to);

        emit MemberRegistered(_to, tokenId);
    }

    /// @notice Является ли адрес действующим участником.
    function isMember(address _account) external view returns (bool) {
        return _memberIndex[_account] != 0;
    }

    /// @notice Полный список верифицированных участников. O(n).
    /// @dev Для production при >1000 участников лучше Merkle-snapshot.
    function getAllMembers() external view returns (address[] memory) {
        return _members;
    }

    /// @notice Количество участников.
    function memberCount() external view returns (uint256) {
        return _members.length;
    }

    /// @notice Был ли адрес когда-либо верифицирован (даже если сейчас нет).
    /// @dev В текущей модели членство необратимо, так что == isMember, но
    ///      оставляем для совместимости и будущих изменений.
    function hasEverBeenMember(address _account) external view returns (bool) {
        return _memberIndex[_account] != 0;
    }

    /// @notice tokenId участника (0, если не участник).
    function getMemberTokenId(address _account) external view returns (uint256) {
        return _memberTokenId[_account];
    }

    // =============================================================
    // Делегирование голоса
    // =============================================================

    /// @notice Текущий делегат участника (address(0) = не делегирован).
    function delegates(address _account) external view returns (address) {
        return _delegates[_account];
    }

    /// @notice Делегировать голос другому участнику.
    /// @dev Хранится в токене; плагин голосования может учитывать это в будущем.
    ///      Сейчас плагин читает votes() только от самого участника.
    function delegate(address _to) external {
        if (_memberIndex[msg.sender] == 0) revert NotMember(msg.sender);
        if (_to == msg.sender) revert SelfDelegation();
        if (_to != address(0) && _memberIndex[_to] == 0) revert NotMember(_to);

        address current = _delegates[msg.sender];
        if (current == _to) return;

        _delegates[msg.sender] = _to;
        emit DelegateChanged(msg.sender, current, _to);
    }

    /// @notice Отозвать делегирование.
    function revokeDelegation() external {
        address current = _delegates[msg.sender];
        if (current == address(0)) return;
        _delegates[msg.sender] = address(0);
        emit DelegateChanged(msg.sender, current, address(0));
    }

    // =============================================================
    // Метаданные
    // =============================================================

    function _baseURI() internal view override returns (string memory) {
        return _baseTokenURI;
    }

    /// @notice Обновить baseURI (только админ).
    function setBaseURI(string calldata _newBaseURI)
        external
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        _baseTokenURI = _newBaseURI;
        emit BaseURIUpdated(_newBaseURI);
    }

    /// @notice Полный URI метаданных токена.
    function tokenURI(uint256 tokenId)
        public
        view
        override
        returns (string memory)
    {
        _requireOwned(tokenId);
        return string.concat(_baseTokenURI, tokenId.toString(), ".json");
    }

    // =============================================================
    // ERC-165
    // =============================================================

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}