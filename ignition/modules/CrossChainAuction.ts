import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";
import AuctionModule from "./Auction.js";

export default buildModule("CrossChainAuctionModule", (m) => {
    const { auction } = m.useModule(AuctionModule)
    const ccauction = m.contract("CrossChainAuction");
    const ccipRouter = m.getParameter("ccipRouter", "0x0BF3dE8c5D3e8A2B34D2BEeB17ABfCeBaf363A59"); // Sepolia CCIP 路由器
    const ccipFeeToken = m.getParameter("ccipFeeToken", "0x779877A7B0D9E8603169DdbD7836e478b4624786"); // Sepolia LINK
    m.encodeFunctionCall(ccauction, "initialize", [
        auction,
        ccipRouter,
        ccipFeeToken,
    ])
    return { ccauction };
});