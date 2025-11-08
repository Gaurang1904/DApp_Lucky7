import { useState } from "react";
import { ethers } from "ethers";

interface WalletConnectProps {
  onConnected: (provider: ethers.BrowserProvider, signer: ethers.Signer, address: string) => void;
}

export default function WalletConnect({ onConnected }: WalletConnectProps) {
  const [address, setAddress] = useState<string | null>(null);

  async function connectWallet(): Promise<void> {
    if (!(window as any).ethereum) {
      alert("Install MetaMask");
      return;
    }

    const provider = new ethers.BrowserProvider((window as any).ethereum);
    const signer = await provider.getSigner();
    const addr = await signer.getAddress();

    setAddress(addr);
    onConnected(provider, signer, addr);
  }

  return (
    <div>
      {!address ? (
        <button onClick={connectWallet}>Connect Wallet</button>
      ) : (
        <p>Connected: {address}</p>
      )}
    </div>
  );
}
