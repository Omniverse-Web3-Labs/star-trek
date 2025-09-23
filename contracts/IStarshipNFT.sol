// SPDX-License-Identifier: MIT

pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC721/IERC721.sol";

/**
 * @title Interface of Starships
 * @dev An NFT or a SBT
**/

interface IStarship is IERC721 {
    function shipArrive(address to, uint256 tokenId) public;
    function shipLeave(uint256 tokenId) public;
}
