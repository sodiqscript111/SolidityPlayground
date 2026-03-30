import hardhat from "hardhat";
const { ethers } = hardhat;

async function main() {
    const Bank = await ethers.getContractFactory("Bank");
    const bank = await Bank.deploy();

    await bank.waitForDeployment();

    console.log("Bank deployed to:", await bank.getAddress());

    // deposit
    await bank.deposit(100);
    console.log("Deposited 100");

    let balance = await bank.getBalance();
    console.log("Balance:", balance.toString());

    // withdraw
    await bank.withdraw(40);
    console.log("Withdrew 40");

    balance = await bank.getBalance();
    console.log("Balance:", balance.toString());

    console.log("\n--- Testing Notetaker ---");
    const Notetaker = await ethers.getContractFactory("Notetaker");
    const notetaker = await Notetaker.deploy();
    
    await notetaker.waitForDeployment();
    console.log("Notetaker deployed to:", await notetaker.getAddress());

    // add note
    let tx1 = await notetaker.addNote("First note content");
    await tx1.wait();
    console.log("Added note: 'First note content'");

    // getNote 
    let note = await notetaker.getNote(0);
    console.log(`getNote(0) result: Content: '${note[0]}', CreatedAt: ${note[1]}`);

    // editNote 
    let tx2 = await notetaker.editNote(0, "Updated note content");
    await tx2.wait();
    console.log("Edited note 0 to: 'Updated note content'");

    // getNote again
    let note2 = await notetaker.getNote(0);
    console.log(`getNote(0) after edit result: Content: '${note2[0]}', CreatedAt: ${note2[1]}`);
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
