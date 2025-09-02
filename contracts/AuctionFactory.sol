// SPDX-License-Identifier: MIT-LICENSED
pragma solidity ^0.8.28;
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import "./Auction.sol";
import "./interfaces/IPriceOracle.sol";
import "./NFT.sol";

contract AuctionFactory is Initializable, UUPSUpgradeable, OwnableUpgradeable {
    address public auctionImplementation;
    address public priceOracle;
    mapping(address => mapping(uint256 => address)) public auctions; // nftContract -> tokenId -> auctionAddress
    address[] public allAuctions;

    event AuctionCreated(
        address indexed seller,
        address indexed nftContract,
        uint256 indexed tokenId,
        uint256 startPriceUsd,
        uint256 startTime,
        uint256 endTime,
        uint256 id
    );

    constructor() {
        _disableInitializers();
    }

    function initialize(
        address _auctionImplementation,
        address _priceOracle
    ) external initializer {
        __Ownable_init();
        __UUPSUpgradeable_init();

        require(
            _auctionImplementation != address(0),
            "AuctionFactory: auction implementation is the zero address"
        );
        auctionImplementation = _auctionImplementation;

        require(
            _priceOracle != address(0),
            "AuctionFactory: price oracle is the zero address"
        );
        priceOracle = _priceOracle;
    }

    function createAuction(
        address nftContract,
        uint256 tokenId,
        uint256 startTime,
        uint256 endTime,
        uint256 startPriceUsd

    ) external returns (address auction) {
        require(
            nftContract != address(0),
            "AuctionFactory: NFT contract is the zero address"
        );
        require(
            auctions[nftContract][tokenId] == address(0),
            "AuctionFactory: auction already exists for this NFT"
        );
        require(startTime < endTime, "AuctionFactory: invalid time range");
        NFT nft = NFT(nftContract);
        require(
            nft.ownerOf(tokenId) == msg.sender,
            "AuctionFactory: caller is not the owner of the NFT"
        );
        

        bytes memory data = abi.encodeWithSelector(
            Auction.initialize.selector,
            msg.sender, // seller
            nftContract, // nftContract
            tokenId, // tokenId
            startTime, // startTime
            endTime, // endTime
            startPriceUsd, // startPriceUsd
            IPriceOracle(priceOracle) // priceOracle
        );        
        auction = deployUUPSProxy(auctionImplementation, data);   
        nft.transferFrom(msg.sender, auction, tokenId);        
        auctions[nftContract][tokenId] = auction;
        allAuctions.push(auction);
    }

    function deployUUPSProxy(
        address implementation,
        bytes memory data
    ) internal returns (address proxy) {
        bytes memory bytecode = abi.encodePacked(
            hex"3d602d80600a3d3981f3363d3d373d3d3d363d73",
            implementation,
            hex"5af43d82803e903d91602b57fd5bf3"
        );

        assembly {
            proxy := create(0, add(bytecode, 0x20), mload(bytecode))
            if iszero(extcodesize(proxy)) {
                revert(0, 0)
            }
        }

        (bool success, ) = proxy.call(data);
        require(success, "AuctionFactory: failed to initialize auction proxy");
    }

    function addressToString(address _addr) public pure returns (string memory) {
        bytes20 addrBytes = bytes20(_addr);
        bytes memory hexStr = new bytes(42); // 0x + 40个十六进制字符
        
        // 前缀 "0x"
        hexStr[0] = '0';
        hexStr[1] = 'x';
        
        // 转换每个字节为两个十六进制字符
        for (uint256 i = 0; i < 20; i++) {
            bytes1 b = addrBytes[i];
            uint8 halfByte1 = uint8(b) >> 4; // 高4位
            uint8 halfByte2 = uint8(b) & 0x0F; // 低4位
            
            // 转换高4位为字符
            hexStr[2 + i * 2] = _hexChar(halfByte1);
            // 转换低4位为字符
            hexStr[3 + i * 2] = _hexChar(halfByte2);
        }
        
        return string(hexStr);
    }
    
    // 辅助函数：将4位数值转换为十六进制字符
    function _hexChar(uint8 _n) private pure returns (bytes1) {
        if (_n < 10) {
            return bytes1(uint8(bytes1('0')) + _n); // 0-9
        } else {
            return bytes1(uint8(bytes1('a')) + (_n - 10)); // a-f
        }
    }
    
    // 示例：将 msg.sender 转换为字符串
    function getSenderAsString() public view returns (string memory) {
        return addressToString(msg.sender);
    }

    function setAuctionImplementation(
        address newImplementation
    ) external onlyOwner {
        require(
            newImplementation != address(0),
            "AuctionFactory: new implementation is the zero address"
        );
        auctionImplementation = newImplementation;
    }

    function setPriceOracle(address newPriceOracle) external onlyOwner {
        require(
            newPriceOracle != address(0),
            "AuctionFactory: new price oracle is the zero address"
        );
        priceOracle = newPriceOracle;
    }

    function getAllAuctions() external view returns (address[] memory) {
        return allAuctions;
    }

    function _authorizeUpgrade(
        address newImplementation
    ) internal override onlyOwner {}
}
