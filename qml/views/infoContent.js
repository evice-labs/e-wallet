.pragma library

var l1NodeMinerStatus = {
    title: "L1 Node & Miner Status",
    what: "Start the Logos Blockchain node module first to mine directly from Wallez and bridge earned L1 rewards into your LEZ Public account.",
    howItWorks: "This EmPoWer mining card is seamlessly integrated with the Logos Blockchain module. Whenever mining runs, both the Fund button in the Blockchain module and the Start Mining button here stay automatically synchronized.",
    states: [
        {
            label: "L1 NODE OFFLINE",
            meaning: "The Logos Blockchain node module is not running or unreachable. Start the Blockchain node module first before mining or bridging from Wallez."
        },
        {
            label: "ONLINE (IDLE)",
            meaning: "Connected to the running Logos Blockchain node module and ready to start mining."
        },
        {
            label: "ONLINE (N TICKETS)",
            meaning: "Connected to the Blockchain node with claimable Proof-of-Work tickets waiting to be claimed and bridged."
        },
        {
            label: "MINING ACTIVE",
            meaning: "Proof-of-Work mining is running and synchronized between the Blockchain module's Fund button and Wallez's Start Mining control."
        },
        {
            label: "MINING (N TICKETS)",
            meaning: "Mining is active and has discovered claimable tickets ready for claiming and bridging to LEZ."
        }
    ]
};

