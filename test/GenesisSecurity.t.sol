// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {GenesisV04Test} from './GenesisV04.t.sol';
import {OKKA} from '../src/Genesis.sol';
contract GenesisSecurityTest is GenesisV04Test {
    function reject(OKKA.Action memory a,string memory reason) internal {
        bytes32 d=token.digest(a);
        bytes[] memory cs=signatures(d,1,6);
        bytes[] memory ts=signatures(d,9,3);
        vm.expectRevert(bytes(reason));
        token.execute(a,cs,ts);
    }
    function testExpired() public {
        OKKA.Action memory a=action(0,1);
        vm.warp(a.deadline+1);
        reject(a,'stale action');
    }
    function testOverAllocation() public {
        reject(action(0,token.remaining(0)+1),'allocation');
    }
    function testZeroEvidence() public {
        OKKA.Action memory a=action(0,1); a.evidence=0;
        reject(a,'evidence');
    }
    function testDuplicateSigner() public {
        OKKA.Action memory a=action(0,1);
        bytes32 d=token.digest(a);
        bytes[] memory cs=signatures(d,1,6);
        bytes[] memory ts=signatures(d,9,3);
        cs[1]=cs[0];
        vm.expectRevert(bytes('signature order'));
        token.execute(a,cs,ts);
    }
    function testWrongCouncil() public {
        OKKA.Action memory a=action(0,1);
        bytes32 d=token.digest(a);
        bytes[] memory cs=signatures(d,20,6);
        bytes[] memory ts=signatures(d,9,3);
        vm.expectRevert(bytes('not signer'));
        token.execute(a,cs,ts);
    }
    function testCrossChainDigest() public {
        OKKA.Action memory a=action(0,1);
        bytes32 d=token.digest(a);
        vm.chainId(block.chainid+1);
        assertNotEq(token.digest(a),d);
    }
    function testCrossContractDigest() public {
        OKKA.Action memory a=action(0,1);
        OKKA other=new OKKA(c,t);
        assertNotEq(token.digest(a),other.digest(a));
    }
    function testOverlappingRotation() public {
        OKKA.Action memory a=OKKA.Action(1,0,t[0],0,0,0,block.timestamp+100);
        bytes[] memory cs=signatures(token.digest(a),1,6);
        vm.expectRevert(bytes('rotation'));
        token.execute(a,cs,new bytes[](0));
    }
    function testAllBucketsExhausted() public {
        for(uint8 i;i<4;i++){
            OKKA.Action memory a=action(i,token.remaining(i));
            a.evidence=keccak256(abi.encode(i));
            run(a);
        }
        assertEq(token.balanceOf(address(token)),token.NETWORK_RESERVE());
        assertEq(token.totalSupply(),token.MAX_SUPPLY());
        reject(action(4,1),'allocation');
    }
}
