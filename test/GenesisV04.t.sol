// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {Test} from 'forge-std/Test.sol';
import {OKKA} from '../src/Genesis.sol';
contract GenesisV04Test is Test {
    OKKA token;
    address[8] c; address[3] t;
    function setUp() public { for(uint i;i<8;i++) c[i]=vm.addr(i+1); for(uint i;i<3;i++) t[i]=vm.addr(i+9); token=new OKKA(c,t); }
    function signatures(bytes32 d,uint start,uint count) internal returns(bytes[] memory s){
        uint[] memory keys=new uint[](count); for(uint i;i<count;i++) keys[i]=start+i;
        for(uint i;i<count;i++) for(uint j=i+1;j<count;j++) if(uint160(vm.addr(keys[i]))>uint160(vm.addr(keys[j]))) (keys[i],keys[j])=(keys[j],keys[i]);
        s=new bytes[](count); for(uint i;i<count;i++){(uint8 v,bytes32 r,bytes32 z)=vm.sign(keys[i],d);s[i]=abi.encodePacked(r,z,v);}
    }
    function action(uint8 bucket,uint amount) internal view returns(OKKA.Action memory){return OKKA.Action(0,bucket,address(0xBEEF),amount,keccak256('test evidence'),token.nonce(),block.timestamp+100);}
    function run(OKKA.Action memory a) internal {bytes32 d=token.digest(a);token.execute(a,signatures(d,1,6),signatures(d,9,3));}
    function testSupply() public view {assertEq(token.totalSupply(),21_000_000_000 ether);assertEq(token.remaining(0),4_410_000_000 ether);assertEq(token.remaining(1),7_350_000_000 ether);assertEq(token.remaining(2),3_990_000_000 ether);assertEq(token.remaining(3),1_050_000_000 ether);assertEq(token.NETWORK_RESERVE(),4_200_000_000 ether);assertEq(token.balanceOf(address(token)),token.totalSupply());}
    function testReleaseAndReplay() public {OKKA.Action memory a=action(0,100 ether);run(a);assertEq(token.balanceOf(address(0xBEEF)),100 ether);bytes32 d=token.digest(a);bytes[] memory cs=signatures(d,1,6);bytes[] memory ts=signatures(d,9,3);vm.expectRevert();token.execute(a,cs,ts);}
    function testRejectFiveCouncil() public {OKKA.Action memory a=action(0,1);bytes32 d=token.digest(a);bytes[] memory cs=signatures(d,1,5);bytes[] memory ts=signatures(d,9,3);vm.expectRevert();token.execute(a,cs,ts);}
    function testRejectTwoTreasury() public {OKKA.Action memory a=action(0,1);bytes32 d=token.digest(a);bytes[] memory cs=signatures(d,1,6);bytes[] memory ts=signatures(d,9,2);vm.expectRevert();token.execute(a,cs,ts);}
    function testNetworkLocked() public {OKKA.Action memory a=action(4,1);bytes32 d=token.digest(a);bytes[] memory cs=signatures(d,1,6);bytes[] memory ts=signatures(d,9,3);vm.expectRevert();token.execute(a,cs,ts);}
    function testDuplicateEvidence() public {run(action(0,1));OKKA.Action memory a=action(1,1);bytes32 d=token.digest(a);bytes[] memory cs=signatures(d,1,6);bytes[] memory ts=signatures(d,9,3);vm.expectRevert();token.execute(a,cs,ts);}
    function testFuzzRelease(uint96 amount) public {uint n=bound(uint(amount),1,token.remaining(0));run(action(0,n));assertEq(token.balanceOf(address(token)),token.totalSupply()-n);assertEq(token.remaining(0),4_410_000_000 ether-n);}
    function testRotation() public {OKKA.Action memory a=OKKA.Action(1,0,vm.addr(20),0,0,0,block.timestamp+100);bytes[] memory cs=signatures(token.digest(a),1,6);token.execute(a,cs,new bytes[](0));assertEq(token.council(0),vm.addr(20));assertEq(token.nonce(),1);}
}
