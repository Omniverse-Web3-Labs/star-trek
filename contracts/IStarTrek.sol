// SPDX-License-Identifier: MIT

pragma solidity ^0.8.9;

import "@omniverselabs/contracts/interfaces/ICrossChain.sol";

/**
 * @title Interface of StarTrek
 * @dev Interface
**/

interface IStarTrek {
     // check how many star diamonds a ship has
    function checkStarDiamonds(uint256 _id) public view returns (uint256);

    // withdraw diamonds. Only the amount of min{`_amount`, `checkStarDiamonds`} will be withdrawed
    // @returns the real withdrawed amount of the star diamonds  
    function withdrawDiamonds(uint256 _amount, uint256 _id) public returns (uint256);

    // Only available on the Main chain
    function createShip(address _to, uint256 _id, uint16 _type) public;

    // docking and treking
    // called by the underlying cross chain infra
    function docking(Payload calldata _payload) external returns (uint256);

    // `_star_name`, `_sc_address`, `_func` is used for starshipnft call on the target chain
    function treking(uint256 _id, bytes calldata _recver, 
                        string calldata _star_name, 
                        bytes calldata _sc_address, 
                        bytes calldata _func) public;
}
