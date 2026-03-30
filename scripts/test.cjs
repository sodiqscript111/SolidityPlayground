const hre = require("hardhat");

async function main() {
    console.log("Bank deployed to:", (await hre.ethers.getContractFactory("Bank")).name);
    const Bank = await hre.ethers.getContractFactory("Bank");
    const bank = await Bank.deploy();

    await bank.waitForDeployment();

    console.log("Bank deployed to:", await bank.getAddress());

    // deposit
    let tx = await bank.deposit(100);
    await tx.wait();
    console.log("Deposited 100");

    let balance = await bank.getBalance();
    console.log("Balance:", balance.toString());

    // withdraw
    tx = await bank.withdraw(40);
    await tx.wait();
    console.log("Withdrew 40");

    balance = await bank.getBalance();
    console.log("Balance:", balance.toString());

    console.log("\n--- Testing Notetaker ---");
    const Notetaker = await hre.ethers.getContractFactory("Notetaker");
    const notetaker = await Notetaker.deploy();
    
    await notetaker.waitForDeployment();
    console.log("Notetaker deployed");

    // add note
    tx = await notetaker.addNote("First note content");
    await tx.wait();
    console.log("Added note: 'First note content'");

    // getNote 
    let note = await notetaker.getNote(0);
    console.log(`getNote(0) result: Content: '${note[0]}', CreatedAt: ${note[1]}`);

    // editNote 
    tx = await notetaker.editNote(0, "Updated note content");
    await tx.wait();
    console.log("Edited note 0 to: 'Updated note content'");

    // getNote again
    let note2 = await notetaker.getNote(0);
    console.log(`getNote(0) after edit result: Content: '${note2[0]}', CreatedAt: ${note2[1]}`);
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
