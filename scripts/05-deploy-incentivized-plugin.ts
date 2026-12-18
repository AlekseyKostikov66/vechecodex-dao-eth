import { ethers } from "hardhat";

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deployer:", deployer.address);

  const vecheTokenAddress = process.env.VECHE_TOKEN_ADDRESS;
  if (!vecheTokenAddress) throw new Error("VECHE_TOKEN_ADDRESS not set in .env");

  // 1) Плагин голосования
  const Setup = await ethers.getContractFactory("IncentivizedVecheVotingSetup");
  const setup = await Setup.deploy();
  await setup.waitForDeployment();
  console.log("IncentivizedVecheVotingSetup:", await setup.getAddress());

  const installData = ethers.AbiCoder.defaultAbiCoder().encode(
    ["address"],
    [vecheTokenAddress]
  );
  console.log("Install data:", installData);

  // 2) ManifestoRegistry (опционально)
  const Manifesto = await ethers.getContractFactory("ManifestoRegistry");
  const manifesto = await Manifesto.deploy();
  await manifesto.waitForDeployment();
  console.log("ManifestoRegistry (implementation):", await manifesto.getAddress());

  console.log("\nГотово. Дальше — через UI Aragon или скрипт установки плагина в DAO.");
}

main().catch((e) => { console.error(e); process.exitCode = 1; });