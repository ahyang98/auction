import { network } from "hardhat";
import { expect } from "chai";


const { ethers } = await network.connect();

describe("Auctions", async () => {
    let owner: any, addr1: any, addr2: any;
    let addrs: any[];
    let nft: any, auction: any, priceOracle: any, auctionFactory: any;
    let auctionProxy: any;
    let erc20token: any;
    let ethUsdFed: any, tokenUsdFed: any;
    before(async () => {        
        [owner, addr1, addr2, ...addrs] = await ethers.getSigners();
        const balance = await ethers.provider.getBalance(owner.address);
        console.log("owner address ", owner.address);
        console.log("ETH:", ethers.formatEther(balance));
        console.log("addr1 address ", addr2.address);
        nft = await ethers.deployContract("NFT", ["NFTFFFFF", "NFT"]);
        erc20token = await ethers.deployContract("MockERC20", ["MYFT", "MFT"]);
        ethUsdFed = await ethers.deployContract("MockPriceFeed", [8, ethers.toBigInt("300000000000")]); // 3000 USD with 18 decimals
        tokenUsdFed = await ethers.deployContract("MockPriceFeed", [8, ethers.toBigInt("100000000000")]); // 1000 USD with 18 decimals
        priceOracle = await ethers.deployContract("PriceOracle"); 
        priceOracle = await ethers.deployContract("MyProxy", [priceOracle.target, priceOracle.interface.encodeFunctionData("initialize")]);
        priceOracle = await ethers.getContractAt("PriceOracle", priceOracle.target);
               
        await priceOracle.setEthUsdPriceFeed(ethUsdFed.target);
        await priceOracle.setTokenPriceFeed(erc20token.target, tokenUsdFed.target);

        auction = await ethers.deployContract("Auction");

        auctionFactory = await ethers.deployContract("AuctionFactory"); 
        auctionFactory = await ethers.deployContract("MyProxy", [auctionFactory.target, 
            auctionFactory.interface.encodeFunctionData("initialize", [auction.target, priceOracle.target])]);
        auctionFactory = await ethers.getContractAt("AuctionFactory", auctionFactory.target);
    });

    it("should deploy", async () => {
        expect(nft.target).to.be.properAddress;
        expect(erc20token.target).to.be.properAddress;
        expect(ethUsdFed.target).to.be.properAddress;
        expect(tokenUsdFed.target).to.be.properAddress;
        expect(auction.target).to.be.properAddress;
        expect(priceOracle.target).to.be.properAddress;
        expect(auctionFactory.target).to.be.properAddress;
    });

    it("should create an auction", async () => {        
        const startTime = Math.floor(Date.now() / 1000) + 60; // 1 minute = require ( now
        const endTime = startTime + 3600; // 1 hour duration
        nft.ownerOf(1).then((owner: any) => { console.log("NFT 1 owner before auction:", owner); });        
        const tx = await nft.setApprovalForAll(auctionFactory.target, true);
        await tx.wait();
        nft.isApprovedForAll(owner.address, auctionFactory.target).then((approved: any) => { console.log("isApprovedForAll:", approved); });
        const auction = await owner.sendTransaction({
            to: auctionFactory.target,
            data: auctionFactory.interface.encodeFunctionData("createAuction", [
                nft.target,
                1,
                startTime,
                endTime,
                10,
            ])});
        await auction.wait();
        const auctionAddress = await auctionFactory.auctions(nft.target, 1);
        console.log("create auction addr:", auctionAddress);
        expect(auctionAddress).to.be.properAddress;
    });
});