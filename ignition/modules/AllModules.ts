
import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";
import AuctionModule from "./Auction.js";
import AuctionFactoryModule from "./AuctionFactory.js";
import CrossChainAuctionModule from "./CrossChainAuction.js";
import NFTModule from "./NFT.js";
import PriceOracleModule from "./PriceOracle.js";
import MockERC20Module from "./mocks/MockERC20.js";
import MockPriceFeedModule from "./mocks/MockPriceFeed.js";
// 导入所有需要部署的模块

export default buildModule("AllModules", (m) => {
    // 依赖其他模块（会自动按依赖顺序部署）
    m.useModule(MockERC20Module);
    m.useModule(MockPriceFeedModule);
    m.useModule(NFTModule);
    m.useModule(PriceOracleModule);
    m.useModule(AuctionModule);
    m.useModule(AuctionFactoryModule);
    m.useModule(CrossChainAuctionModule);
    // 该模块本身不部署合约，返回空对象
    return {};
});