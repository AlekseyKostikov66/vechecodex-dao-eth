import { HardhatUserConfig } from "hardhat/config";
import "@nomicfoundation/hardhat-toolbox";
import * as dotenv from "dotenv";

dotenv.config();

const PRIVATE_KEY = process.env.PRIVATE_KEY || "";
const ARBISCAN_API_KEY = process.env.ARBISCAN_API_KEY || "";

const config: HardhatUserConfig = {
  solidity: {
    version: "0.8.27",
    settings: {
      viaIR: true, // <-- ЭТА СТРОКА РЕШАЕТ ПРОБЛЕМУ
      evmVersion: "cancun",
      optimizer: {
        enabled: true,
        runs: 200,
      },
    },
  },
  networks: {
    // Локальная сеть для тестов (всегда работает, ключ не нужен)
    hardhat: {
      chainId: 31337,
    },
    // Сети Arbitrum добавляются ТОЛЬКО если ключ существует и имеет правильную длину (64 символа)
    ...(PRIVATE_KEY && PRIVATE_KEY.length === 64
      ? {
          arbitrumSepolia: {
            url: "https://sepolia-rollup.arbitrum.io/rpc",
            chainId: 421614,
            accounts: [PRIVATE_KEY],
          },
          arbitrum: {
            url: "https://arb1.arbitrum.io/rpc",
            chainId: 42161,
            accounts: [PRIVATE_KEY],
          },
        }
      : {}),
  },
  etherscan: {
    apiKey: {
      arbitrumOne: ARBISCAN_API_KEY,
      arbitrumSepolia: ARBISCAN_API_KEY,
    },
  },
};

export default config;