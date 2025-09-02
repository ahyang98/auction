import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";
import AuctionModule from "./Auction.js";
import PriceOracleModule from "./PriceOracle.js";

export default buildModule("AuctionFactoryModule", (m) => {
    const { auction } = m.useModule(AuctionModule)
    const { priceOralce: priceOracleProxy } = m.useModule(PriceOracleModule);

    const factory = m.contract("AuctionFactory");

    m.encodeFunctionCall(factory, "initialize", [
        auction,
        priceOracleProxy
    ])
    
    return { factory };
});