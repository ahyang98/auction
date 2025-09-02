import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";
import MockERC20Module from "./mocks/MockERC20.js";
export default buildModule("PriceOracleModule", (m) => {
    const {token}  = m.useModule(MockERC20Module);
    const priceOralce = m.contract("PriceOracle");

    m.encodeFunctionCall(priceOralce, "initialize")        

    // m.call(priceOralce, "setEthUsdPriceFeed",[m.getParameter("ethUsdPriceFeeds", ["0x694AA1769357215DE4FAC081bf1f309aDC325306"])]) // ETH
    // m.call(priceOralce, "setTokenPriceFeed",[token, m.getParameter("tokenUsdPriceFeeds", ["0x14866185B1962B63C3Ea9E03Bc1da838bab34C19"])])// DAI

    return { priceOralce };
});