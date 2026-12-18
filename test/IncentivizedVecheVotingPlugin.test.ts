import { expect } from "chai";
import { ethers } from "hardhat";

describe("IncentivizedVecheVotingPlugin (Диагностика)", function () {
  let plugin: any, vecheToken: any, daoMock: any;
  let owner: any, alice: any, bob: any;

  beforeEach(async () => {
    console.log("🚀 TEST: Начало beforeEach");
    [owner, alice, bob] = await ethers.getSigners();

    console.log("🚀 TEST: Деплой VecheToken...");
    const VecheToken = await ethers.getContractFactory("VecheToken");
    vecheToken = await VecheToken.deploy("Veche", "VEC", "", owner.address);
    await vecheToken.waitForDeployment();

    console.log("🚀 TEST: Деплой DAOMock...");
    const DAOMock = await ethers.getContractFactory("DAOMock");
    daoMock = await DAOMock.deploy();
    await daoMock.waitForDeployment();

    console.log("🚀 TEST: Деплой Plugin...");
    const Plugin = await ethers.getContractFactory("IncentivizedVecheVotingPlugin");
    plugin = await Plugin.deploy();
    await plugin.waitForDeployment();

    console.log("🚀 TEST: Инициализация Plugin...");
    // ТЕПЕРЬ ЭТА СТРОКА ДОЛЖНА ПРОЙТИ УСПЕШНО!
    await plugin.initialize(await daoMock.getAddress(), await vecheToken.getAddress());
    console.log("✅ TEST: Plugin успешно инициализирован");

    console.log("🚀 TEST: Регистрация alice...");
    await vecheToken.connect(owner).registerMember(alice.address);
    
    console.log("🚀 TEST: Регистрация bob...");
    await vecheToken.connect(owner).registerMember(bob.address);
    
    console.log("🎉 TEST: beforeEach успешно завершен!");
  });

  it("ДИАГНОСТИКА: Вызов createProposal", async () => {
    const now = Math.floor(Date.now() / 1000);

    console.log("🚀 TEST: Вызов createProposal...");
    const tx = await plugin.connect(alice).createProposal("0x", [], now, now + 86400, "0x");
    const receipt = await tx.wait();
    
    console.log("✅ TEST: Предложение создано успешно! Status:", receipt.status);
    expect(receipt.status).to.equal(1);
  });
});