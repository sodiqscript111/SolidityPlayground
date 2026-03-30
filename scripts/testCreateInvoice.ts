import { network } from "hardhat";

async function main() {
    console.log("\n--- Testing CreateInvoice ---");

    const { ethers } = await network.connect();

    const [owner, merchant, customer] = await ethers.getSigners();

    const CreateInvoice = await ethers.getContractFactory("CreateInvoice");
    const createInvoice = await CreateInvoice.deploy();

    await createInvoice.waitForDeployment();

    console.log("CreateInvoice deployed to:", await createInvoice.getAddress());

    const cost = ethers.parseEther("1.0");

    await (await createInvoice.connect(merchant).createInvoice("Web Design Services", cost)).wait();

    const invoice = await createInvoice.invoices(merchant.address, 0);
    console.log("Invoice:", invoice);

    await (await createInvoice.connect(customer).payInvoice(merchant.address, 0, {
        value: cost
    })).wait();

    const updated = await createInvoice.invoices(merchant.address, 0);
    console.log("Updated:", updated);
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
