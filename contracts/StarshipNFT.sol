// SPDX-License-Identifier: MIT

pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

import "./IStarshipNFT.sol";

/**
 * @title Starships
 * @dev An NFT or a SBT
**/

contract Starship is ERC721, Ownable, IStarship {

    // system parameters
    address private _sys_star_trek;

    function setManager(address _manager) public onlyOwner {
        _owner = _manager;
    }

    function setStarTrek(address _star_trek) public onlyOwner {
        _sys_star_trek = _star_trek;
    }

    // ship operations
    // function createShip(address _to, uint256 tokenId) public {
    //     require(msg.sender == _sys_star_trek, "Invalid Operator for `shipArrive`");
    //     _mint(_to, tokenId);
    // }

    function shipArrive(address _to, uint256 tokenId) public {
        // require((msg.sender == _owner) || (msg.sender == _sys_star_trek), "Invalid Operator for `shipArrive`");
        require(msg.sender == _sys_star_trek, "Invalid Operator for `shipArrive`");
        _mint(_to, tokenId);
    }

    function shipLeave(uint256 tokenId) public {
        // require((msg.sender == _owner) || (msg.sender == _sys_star_trek), "Invalid Operator for `shipArrive`");
        require(msg.sender == _sys_star_trek, "Invalid Operator for `shipArrive`");
        _burn(tokenId);
    }
}
