// SPDX-License-Identifier: MIT

pragma solidity ^0.8.9;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@omniverselabs/contracts/interfaces/ICrossChain.sol";

import "./IStarshipNFT.sol";
import "./IStarTrek.sol";

/**
 * @title StarTrek
 * @dev Implement the workflow of the star trek on one chain
**/


struct StarshipInfo {
    // from star name to collected resources on the star
    mapping (string => uint256) diamond_shards;

    // the id of the ship, the same as the `tokenId`
    uint256 shipId;

    // the ship_type, which determines the image of the ship
    uint16 ship_type;

    // the level of the ship, which influents the collection speed of the ship
    uint16 ship_level;

    // the block height when arriving the star
    uint256 start_block;

    // used to check if an element exists
    bool is_value;
}

contract StarTrek is Ownable {
    // ...

    // Members...//////////////////////////////////////////////////////////
    string private _local_star_name;

    // store the names of the stars. Only initialization and owner
    string[] private _stars;

    // from tokenId (shipId) to the information of starships
    mapping (uint256 => StarshipInfo) private _docked_ships;

    // System parameters.../////
    
    // Member of stars
    // the growth rate of the resources on this star
    // from star name the address of the `Starships` smart contracts
    mapping (string => address) private _sys_star_alliance;

    uint256 private _sys_growth_rate;

    // only available on the Main chain
    address private _sys_diamond_bazaar;

    address private _sys_starshipnft;

    address private _sys_cross_chain;
    // ...System parameters/////

    // ...Members//////////////////////////////////////////////////////////

    // Functions...////////////////////////////////////////////////////////

    // check how many star diamonds a ship has
    function checkStarDiamonds(uint256 _id) public view returns (uint256) {
        require(_docked_ships[_id].is_value, "The starship is not docking in this plallet!");
        
        uint256 min_shards = type(uint256).max;
        
        for (uint256 i = 0; i < _stars.length; ++i) {
            uint256 shards_num = _docked_ships[_id].diamond_shards[_stars[i]];
            if (shards_num < min_shards) {
                min_shards = shards_num;
            }
        }

        return min_shards;
    }

    // withdraw diamonds. Only the amount of min{`_amount`, `checkStarDiamonds`} will be withdrawed
    // @returns the real withdrawed amount of the star diamonds  
    function withdrawDiamonds(uint256 _amount, uint256 _id) public returns (uint256) {
        require(msg.sender == _sys_diamond_bazaar, "Invalid diamond facotry");
        // require(IStarship(_sys_starshipnft).ownerOf(_id) == tx.origin, "Invalid operator");

        uint256 withdraw_amount = checkStarDiamonds(_id);
        if (withdraw_amount > _amount) {
            withdraw_amount = _amount;
        }

        for (uint256 i = 0; i < _stars.length; ++i) {
            _docked_ships[_id].diamond_shards[_stars[i]] -= withdraw_amount;
        }

        return true;
    }

    // Only available on the Main chain
    function createShip(address _to, uint256 _id, uint16 _type) public {
        require(msg.sender == _sys_diamond_bazaar, "Invalid ship creator");

        IStarship(_sys_starshipnft).shipArrive(_to, _id);

        StarshipInfo storage newShip = _docked_ships[_id];
        newShip.shipId = _id;
        newShip.ship_type = _type;
        newShip.ship_level = 1;
        newShip.start_block = block.number;
        newShip.is_value = true;
    }

    // docking and treking
    // called by the underlying cross chain infra
    function docking(Payload calldata _payload) external returns (uint256) {
        require(msg.sender == _sys_cross_chain, "Invalid docking operator");

        uint256 idx = 0;
        (bytes memory recver) = abi.decode(_payload.items[idx].value, (bytes));
        ++idx;
        (uint256 memory shipId) = abi.decode(_payload.items[idx].value, (uint256));
        ++idx;

        // mint ship nft first
        IStarship(_sys_starshipnft).shipArrive(address(recver), shipId);

        // after successfully mint
        StarshipInfo storage newShip = _docked_ships[shipId];
        newShip.shipId = shipId;
        newShip.ship_type = abi.decode(_payload.items[idx].value, (uint16));
        ++idx;
        newShip.ship_level = abi.decode(_payload.items[idx].value, (uint16));
        ++idx;

        for (; idx < _payload.items.length; ++idx) {
            newShip.diamond_shards[_payload.items[idx].name] = abi.decode(_payload.items[idx].value, (uint256));
        }

        newShip.start_block = block.number;
        newShip.is_value = true;
    }

    // `_star_name`, `_sc_address`, `_func` is used for starshipnft call on the target chain
    function treking(uint256 _id, bytes calldata _recver, 
                        string calldata _star_name, 
                        bytes calldata _sc_address, 
                        bytes calldata _func) public {
        
        require(_docked_ships[_id].is_value, "shi does not exist");
        require(IStarship(_sys_starshipnft).ownerOf(_id) == msg.sender, "Invalid owner of the ship");

        collectionSettle(_id);

        Payload memory data;
        // encode cross chain Payload
        data.items = new PayloadItem[](5 + _stars.length);

        uint256 idx = 0;
        // 0: to address
        PayloadItem memory item0 = data.items[idx];
        item0.name = "recver";
        item0.msgType = MsgType.Bytes;
        item0.value = abi.encode(_recver);
        ++idx;

        // 1: uint256 shipId;
        PayloadItem memory item1 = data.items[idx];
        item1.name = "id";
        item1.msgType = MsgType.EvmU128;
        item1.value = abi.encode(uint128(_docked_ships[_id].shipId));
        ++idx;

        // 2: uint16 ship_type;
        PayloadItem memory item2 = data.items[idx];
        item2.name = "type";
        item2.msgType = MsgType.EvmU16;
        item2.value = abi.encode(_docked_ships[_id].ship_type);
        ++idx;

        // 3: uint256 ship_level;
        PayloadItem memory item3 = data.items[idx];
        item3.name = "level";
        item3.msgType = MsgType.EvmU16;
        item3.value = abi.encode(_docked_ships[_id].ship_level);
        ++idx;

        // // 4: uint256 start_block;
        // PayloadItem memory item4 = data.items[idx];
        // item4.name = "start";
        // item4.msgType = MsgType.EvmU128;
        // item4.value = abi.encode(uint128(_docked_ships[_id].start_block));
        // ++idx;

        // 5~5+number of stars: mapping (string => uint256) diamond_shards;
        for (uint256 i = 0; i < _stars.length; ++i) {
            PayloadItem memory item_shard = data.items[idx];
            item_shard.name = _stars[i];
            item_shard.msgType = MsgType.EvmU128;
            item_shard.value = abi.encode(uint128(_docked_ships[_id].diamond_shards[_stars[i]]));
            ++idx;
        }

        // clear locally
        delete _docked_ships[_id];
        IStarship(_sys_starshipnft).shipLeave(_id);

        // make cross chain call
        ISentMessage memory message;
        message.toChain = _star_name;
        message.session = Session(0, 0, "", "", "");
        message.content = Content(_sc_address, _func, data);

        crossChainContract.sendMessage(message);
    }

    // local settlement
    function calcReward(uint256 _start_block) public view returns(uint256) {
        return (block.number > _start_block) ? (block.number - _start_block) : 0;
    }

    function collectionSettle(uint256 _id) {
        require(_docked_ships[_id].is_value, "The ship does not exist");

        _docked_ships[_id].diamond_shards[_local_star_name] += calcReward( _docked_ships[_id].start_block);
        _docked_ships[_id].start_block = block.number;
    }

    // system settings...///////////////////////////////////////

    // Stars are set in the initiallization. And owner can set the stars after init
    function addStar(string memory _name, address _address) public onlyOwner {
        for (uint256 i = 0; i < _stars.length; ++i) {
            if (_stars[i] == _name) {
                return;
            }
        }

        _stars.push(_name);
        _sys_star_alliance[_name] = _address;
    }

    function deleteStar(string memory _name) public onlyOwner {
        for (uint256 i = 0; i < _stars.length; ++i) {
            if (_stars[i] == _name) {
                delete _sys_star_alliance[_stars[i]];
                
                _stars[i] = _stars[_stars.length - 1];
                _stars.pop();
                break;
            }
        }
    }

    function setRatio(uint256 growth_rate) public onlyOwner {
        _sys_growth_rate = growth_rate;
    }

    function setDiamondBazaar(address _sdb_addr) public onlyOwner  {
        _sys_diamond_bazaar = _sdb_addr;
    }

    function  setStarshipnft(address _snft_addr) {
        _sys_starshipnft = _snft_addr;
    }

    function setCrossChain(address _cc_addr) public onlyOwner  {
        _sys_cross_chain = _cc_addr;
    }

    // ...system settings///////////////////////////////////////


    // ...Functions////////////////////////////////////////////////////////

    // ...
}
