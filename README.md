# Dev Project

GitHub Link: Click [here](https://github.com/ArcaLunar/DomainRegistrarDApp)

## Dependency Install

To install necessary packages, run the following commands to install JS packages:

```shell
yarn install # or `npm install` if you use npm as package manager.
```

1. This project uses [`foundry`](https://getfoundry.sh/introduction/installation) toolchain for smart contract development and testing. Click on the link to install it.

2. This project uses `uv` and Python to start a frontend server. Click [here](https://docs.astral.sh/uv/getting-started/installation/) to see how to install uv.

3. Make sure that you have `Node.js` environment installed. One way is to install it via [`nvm`](https://github.com/nvm-sh/nvm?tab=readme-ov-file#installing-and-updating).

4. This project uses <u>MetaMask</u> wallet for account management in frontend. You will need to install MetaMask extension in your browser.

## Deployment

### One Script

Run the following script to automatically deploy the local blockchain

```shell
chmod +x deploy.sh # grant execute permission
./deploy.sh
```

### Start Manually

1. Start local blockchain (anvil):

```shell
anvil
```

2. Start a new terminal and run the following to deploy contracts:

```shell
forge script script/Deploy.s.sol:InitializedAuctionHostScript \
    --rpc-url http://127.0.0.1:8545 \
    --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 \
    --broadcast
```

3. start a new terminal and run the following to start backend server:

```shell
cd backend && node server.js
```

4. start a new terminal and run the following to start frontend server:

```shell
cd frontend && uv run python -m http.server 8000
```

5. And now, open your brower to visit `http://localhost:8000` to access the frontend. (After bidding, DO NOT refresh the page to avoid losing bidding data).

## Run Tests

To run the tests, use the following command:

```shell
forge test
```

---

## Project Structure

- `test/`: Contains the test scripts for smart contracts.
- `script/`: Contains deployment scripts for smart contracts.
- `src/`: Contains the smart contract source code.
  - `Host.sol`: Main contract for domain auction management.
  - `DomainStorage.sol`: Contract for managing domain ownership.
  - `AuctionHistory.sol`: Contract for recording auction history.
  - `Auction.sol`: Contract for individual auction logic.
  - `utils/`: Contains utility contracts and libraries.
    - `DomainFormatter.sol`: Library for formatting domain names.
    - `Structures.sol`: Data structures for auctioning.
    - `Summary.sol`: Data structure for auction summary.
- `frontend/`: Contains the frontend code for interacting with the smart contracts.
- `backend/`: Contains the backend server code for handling auction finalization.
  - `server.js`: Main server file for handling requests.
  - `test/`: Contains testing scripts for the backend server.
  - `src/`: Contains the source code for the backend server.
    - `config/`: Configuration files.
    - `routes/`: API route handlers.
    - `services/`: Indeed only used for ABI retrieval.
- `deploy.sh`: Script to automate the deployment of the local blockchain and contracts.
