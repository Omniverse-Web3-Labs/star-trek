// SPDX-License-Identifier: MIT

pragma solidity ^0.8.9;

import "@openzeppelin/contracts/access/Ownable.sol";

import "./IStarshipNFT.sol";
import "./IStarTrek.sol";

/**
 * @title star diamond bazaar
 * @dev 
 * @deploy Only the main chain
**/

contract StarDiamondBazaar is Ownable {
    uint256 public currentShipId;

    // exchange ratio
    // uint256 public exchangeRatio;

    mapping (address => uint256) private _balances;

    // system parameters
    address private _sys_starshipnft;
    address private _sys_star_trek;

    // diamonds needed to create ship
    uint256 public diamonds4Ship;

    /////////////////////////////////////////////////////////////////////////////////////////////

    constructor() {
        diamonds4Ship = 604800;
    }
    
    // test only
    function diamondFaucet() public {
        require(_balances[msg.sender] == 0, "One address can only faucet once");

        _balances[msg.sender] = diamonds4Ship + 1;
    }

    function createShip(uint16 _type) public {
        require(_balances[msg.sender] > diamonds4Ship, "Not enough diamonds");

        _balances[msg.sender] -= diamonds4Ship;
        IStarTrek(_sys_star_trek).createShip(msg.sender, currentShipId, _type);
        ++currentShipId;
    }

    function fetchDiamondsFromShip(uint256 _amount, uint256 _id) public {
        require(IStarship(_sys_starshipnft).ownerOf(_id) == msg.sender, "Invalid sender");

        uint256 fetched_amount = IStarTrek(_sys_star_trek).withdrawDiamonds(_amount, _id);

        _balances[msg.sender] += fetched_amount;
    }

    // system settings
    function setStarshipnft(address _snft_addr) public onlyOwner {
        _sys_starshipnft = _snft_addr;
    }

    function setStarTrek(address _st_addr) public onlyOwner {
        _sys_star_trek = _st_addr;
    }
}
