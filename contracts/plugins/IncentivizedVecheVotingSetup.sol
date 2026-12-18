// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.26;

import {IPluginSetup} from "@aragon/osx-commons-contracts/src/plugin/setup/IPluginSetup.sol";
import {PermissionLib} from "@aragon/osx-commons-contracts/src/permission/PermissionLib.sol";
import {IDAO} from "@aragon/osx-commons-contracts/src/dao/IDAO.sol";
import {Clones} from "@openzeppelin/contracts/proxy/Clones.sol";

import {IncentivizedVecheVotingPlugin} from "./IncentivizedVecheVotingPlugin.sol";
import {VecheToken} from "../VecheToken.sol";

contract IncentivizedVecheVotingSetup is IPluginSetup {
    // Адрес реализации плагина, который будет клонироваться
    address private immutable _implementation;

    constructor() {
        // Разворачиваем реализацию один раз при деплое самого Setup-контракта
        _implementation = address(new IncentivizedVecheVotingPlugin());
    }

    /// @inheritdoc IPluginSetup
    function implementation() external view override returns (address) {
        return _implementation;
    }

    /// @inheritdoc IPluginSetup
    function prepareInstallation(
        address _dao,
        bytes calldata _data
    ) external override returns (address plugin, PreparedSetupData memory preparedSetupData) {
        // Декодируем данные (адрес токена Veche)
        (address vecheToken) = abi.decode(_data, (address));

        // Клонируем реализацию (стандартный паттерн для PluginCloneable в Aragon OSx)
        plugin = Clones.clone(_implementation);

        // Инициализируем клон
        IncentivizedVecheVotingPlugin(payable(plugin)).initialize(
            IDAO(_dao),
            VecheToken(vecheToken)
        );

        // Настраиваем разрешения для плагина
        PermissionLib.MultiTargetPermission[] memory permissions = new PermissionLib.MultiTargetPermission[](2);

        // 1. Право на выполнение (EXECUTE_PERMISSION)
        permissions[0] = PermissionLib.MultiTargetPermission({
            operation: PermissionLib.Operation.Grant,
            where: _dao,
            who: plugin,
            condition: PermissionLib.NO_CONDITION,
            permissionId: keccak256("EXECUTE_PERMISSION")
        });

        // 2. Право на паузу (PAUSE_PERMISSION)
        permissions[1] = PermissionLib.MultiTargetPermission({
            operation: PermissionLib.Operation.Grant,
            where: _dao,
            who: plugin,
            condition: PermissionLib.NO_CONDITION,
            permissionId: keccak256("PAUSE_PERMISSION")
        });

        preparedSetupData.permissions = permissions;
    }

    /// @inheritdoc IPluginSetup
    function prepareUninstallation(
        address _dao,
        SetupPayload calldata _payload
    ) external view override returns (PermissionLib.MultiTargetPermission[] memory permissions) {
        // Создаем массив разрешений длиной 2 для отзыва прав
        permissions = new PermissionLib.MultiTargetPermission[](2);
        
        // 1. Отзыв права на выполнение
        permissions[0] = PermissionLib.MultiTargetPermission({
            operation: PermissionLib.Operation.Revoke,
            where: _dao,
            who: _payload.plugin,
            condition: PermissionLib.NO_CONDITION,
            permissionId: keccak256("EXECUTE_PERMISSION")
        });

        // 2. Отзыв права на паузу
        permissions[1] = PermissionLib.MultiTargetPermission({
            operation: PermissionLib.Operation.Revoke,
            where: _dao,
            who: _payload.plugin,
            condition: PermissionLib.NO_CONDITION,
            permissionId: keccak256("PAUSE_PERMISSION")
        });
    }

    /// @inheritdoc IPluginSetup
    function prepareUpdate(
        address _dao,
        uint16 _currentBuild,
        SetupPayload calldata _payload
    ) external pure override returns (bytes memory initPayload, PreparedSetupData memory preparedSetupData) {
        // Для простоты обновлений пока не поддерживаем или возвращаем пустые данные
        revert("Update not supported yet");
    }
}