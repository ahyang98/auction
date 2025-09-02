// SPDX-License-Identifier: MIT-LICENSED
pragma solidity ^0.8.28;

interface IPriceOracle {    
    function getEthUsdPrice() external view returns (uint256);
    function getTokenUsdPrice(address token) external view returns (uint256);
}