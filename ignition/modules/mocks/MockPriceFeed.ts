import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";

export default buildModule("MockPriceFeedModule", (m) => {
  const ethUsd = m.contract("MockPriceFeed",["8","300000000000"],{id:"MockPriceFeedEthUsd"}); // 3000 USD with 18 decimals
  const tokenUsd = m.contract("MockPriceFeed",["8","100000000000"],{id:"MockPriceFeedTokenUsd"}); // 1000 USD with 18 decimals
  return { ethUsd, tokenUsd };
});