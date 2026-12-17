// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {ERC20} from '@openzeppelin/contracts/token/ERC20/ERC20.sol';
import {ECDSA} from '@openzeppelin/contracts/utils/cryptography/ECDSA.sol';

/// @notice Testnet candidate. Network allocation has no release path in this revision.
contract OKKA is ERC20 {
    uint256 public constant MAX_SUPPLY = 21_000_000_000 ether;
    uint256 public constant COUNCIL_THRESHOLD = 6;
    uint256 public constant TREASURY_THRESHOLD = 3;
    uint256 public constant NETWORK_RESERVE = 4_200_000_000 ether;
    bytes32 private constant DOMAIN = keccak256('EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)');
    bytes32 private constant ACTION = keccak256('Action(uint8 kind,uint8 bucket,address recipient,uint256 amount,bytes32 evidence,uint256 nonce,uint256 deadline)');
    address[8] public council;
    address[3] public treasury;
    uint256[4] public remaining;
    uint256 public nonce;
    mapping(bytes32 => bool) public usedEvidence;
    struct Action { uint8 kind; uint8 bucket; address recipient; uint256 amount; bytes32 evidence; uint256 nonce; uint256 deadline; }
    event Released(uint8 indexed bucket,address indexed recipient,uint256 amount,bytes32 evidence,uint256 nonce);
    event Rotated(uint8 indexed group,uint256 indexed index,address oldSigner,address newSigner,uint256 nonce);
    constructor(address[8] memory c,address[3] memory t) ERC20('OKKA','OKKA') {
        for(uint256 i;i<8;i++){ require(c[i]!=address(0) && !_member(c[i]),'invalid council'); council[i]=c[i]; }
        for(uint256 i;i<3;i++){ require(t[i]!=address(0) && !_member(t[i]),'invalid treasury'); treasury[i]=t[i]; }
        remaining = [uint256(4_410_000_000 ether),7_350_000_000 ether,3_990_000_000 ether,1_050_000_000 ether];
        _mint(address(this),MAX_SUPPLY);
    }
    function _member(address a) private view returns(bool){
        for(uint256 i;i<8;i++) if(council[i]==a) return true;
        for(uint256 i;i<3;i++) if(treasury[i]==a) return true;
        return false;
    }
    function digest(Action calldata a) public view returns(bytes32){
        bytes32 d=keccak256(abi.encode(DOMAIN,keccak256('OKKA'),keccak256('0.4'),block.chainid,address(this)));
        return keccak256(abi.encodePacked(hex'1901',d,keccak256(abi.encode(ACTION,a.kind,a.bucket,a.recipient,a.amount,a.evidence,a.nonce,a.deadline))));
    }
    function _check(bytes32 d,bytes[] calldata sigs,bool isTreasury) private view {
        uint256 n=isTreasury?3:6; require(sigs.length==n,'signature count');
        address prev;
        for(uint256 i;i<n;i++){
            address s=ECDSA.recover(d,sigs[i]); require(uint160(s)>uint160(prev),'signature order'); prev=s;
            bool found;
            if(isTreasury){ for(uint256 j;j<3;j++) if(treasury[j]==s) found=true; }
            else { for(uint256 j;j<8;j++) if(council[j]==s) found=true; }
            require(found,'not signer');
        }
    }
    function execute(Action calldata a,bytes[] calldata c,bytes[] calldata t) external {
        require(a.nonce==nonce && block.timestamp<=a.deadline,'stale action');
        require(a.recipient!=address(0) && a.recipient!=address(this),'recipient');
        bytes32 d=digest(a); _check(d,c,false);
        if(a.kind!=1) _check(d,t,true); else require(t.length==0,'unexpected signatures');
        nonce++;
        if(a.kind==0){
            require(a.bucket<4 && a.amount>0 && a.amount<=remaining[a.bucket],'allocation');
            require(a.evidence!=bytes32(0) && !usedEvidence[a.evidence],'evidence');
            usedEvidence[a.evidence]=true; remaining[a.bucket]-=a.amount;
            _transfer(address(this),a.recipient,a.amount);
            emit Released(a.bucket,a.recipient,a.amount,a.evidence,a.nonce);
        } else if(a.kind==1 || a.kind==2){
            require(a.amount==0 && a.evidence==bytes32(0) && !_member(a.recipient),'rotation');
            address old;
            if(a.kind==1){require(a.bucket<8,'index');old=council[a.bucket];council[a.bucket]=a.recipient;}
            else {require(a.bucket<3,'index');old=treasury[a.bucket];treasury[a.bucket]=a.recipient;}
            emit Rotated(a.kind,a.bucket,old,a.recipient,a.nonce);
        } else revert('unknown action');
    }
}
