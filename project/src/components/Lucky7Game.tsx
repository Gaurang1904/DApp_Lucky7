import { useEffect, useState } from "react";
import {
  Dice1,
  Dice2,
  Dice3,
  Dice4,
  Dice5,
  Dice6,
  Sparkles,
} from "lucide-react";
import BetSelector from "./BetSelector";
import NumberGrid from "./NumberGrid";
import GameResult from "./GameResult";
import { BrowserProvider } from "ethers";
import { ConnectButton } from "@rainbow-me/rainbowkit";

type BetType = "even" | "odd" | "seven" | number;
interface Window {
  ethereum?: any;
}
interface GameResult {
  roll: number;
  won: boolean;
  payout: number;
}

function Lucky7Game() {
  const [balance, setBalance] = useState(1000);
  const [betAmount, setBetAmount] = useState(10);
  const [selectedBet, setSelectedBet] = useState<BetType | null>(null);
  const [isRolling, setIsRolling] = useState(false);
  const [gameResult, setGameResult] = useState<GameResult | null>(null);
  const [currentDice, setCurrentDice] = useState<number[]>([1, 1]);

  // ---------- WALLET CONNECT ----------
  const [account, setAccount] = useState<string | null>(null);
  const [provider, setProvider] = useState<BrowserProvider | null>(null);

  async function connectWallet() {
    if (!window.ethereum) {
      alert("MetaMask not found");
      return;
    }
    const prov = new BrowserProvider(window.ethereum);
    await prov.send("eth_requestAccounts", []);
    const signer = await prov.getSigner();
    setProvider(prov);
    setAccount(await signer.getAddress());
  }

  useEffect(() => {
    if (!window.ethereum) return;
    const prov = new BrowserProvider(window.ethereum);
    prov.listAccounts().then((accs) => {
      if (accs.length > 0) {
        setProvider(prov);
        setAccount(accs[0].address);
      }
    });
  }, []);
  // ------------------------------------

  const rollDice = () => {
    if (!selectedBet || betAmount <= 0 || betAmount > balance) return;

    setIsRolling(true);
    setGameResult(null);
    setBalance(balance - betAmount);

    let rollCount = 0;
    const maxRolls = 15;
    const rollInterval = setInterval(() => {
      const dice1 = Math.floor(Math.random() * 6) + 1;
      const dice2 = Math.floor(Math.random() * 6) + 1;
      setCurrentDice([dice1, dice2]);
      rollCount++;

      if (rollCount >= maxRolls) {
        clearInterval(rollInterval);
        const finalDice1 = Math.floor(Math.random() * 6) + 1;
        const finalDice2 = Math.floor(Math.random() * 6) + 1;
        const total = finalDice1 + finalDice2;
        setCurrentDice([finalDice1, finalDice2]);

        const result = calculateWin(total, selectedBet, betAmount);
        setGameResult(result);

        if (result.won) setBalance((prev) => prev + result.payout);

        setIsRolling(false);
      }
    }, 100);
  };

  const calculateWin = (
    roll: number,
    bet: BetType,
    amount: number
  ): GameResult => {
    let won = false;
    let multiplier = 0;

    if (bet === "even" && roll % 2 === 0) {
      won = true;
      multiplier = 2;
    } else if (bet === "odd" && roll % 2 === 1) {
      won = true;
      multiplier = 2;
    } else if (bet === "seven" && roll === 7) {
      won = true;
      multiplier = 7;
    } else if (typeof bet === "number" && bet === roll) {
      won = true;
      multiplier = 4;
    }

    return { roll, won, payout: won ? amount * multiplier : 0 };
  };

  const resetGame = () => {
    setGameResult(null);
    setSelectedBet(null);
  };

  const getDiceIcon = (value: number) => {
    const iconClass = "w-full h-full";
    switch (value) {
      case 1:
        return <Dice1 className={iconClass} />;
      case 2:
        return <Dice2 className={iconClass} />;
      case 3:
        return <Dice3 className={iconClass} />;
      case 4:
        return <Dice4 className={iconClass} />;
      case 5:
        return <Dice5 className={iconClass} />;
      case 6:
        return <Dice6 className={iconClass} />;
      default:
        return <Dice1 className={iconClass} />;
    }
  };

  return (
    <div className="min-h-screen bg-black text-white flex flex-col">
      <header className="border-b border-white/20 py-6 px-4">
        <div className="max-w-6xl mx-auto flex items-center justify-between">
          <div className="flex items-center gap-3">
            <Sparkles className="w-8 h-8" />
            <h1 className="text-3xl font-bold tracking-tight">LUCKY 7</h1>
          </div>

          {/* Wallet Connect */}
          <ConnectButton />
        </div>
      </header>

      <main className="flex-1 px-4 py-8">
        <div className="max-w-6xl mx-auto space-y-8">
          <div className="bg-white/5 border border-white/10 rounded-lg p-8">
            <div className="flex items-center justify-center gap-8 mb-8">
              <div
                className={`w-24 h-24 bg-white text-black rounded-lg flex items-center justify-center transition-transform ${
                  isRolling ? "animate-bounce" : ""
                }`}
              >
                {getDiceIcon(currentDice[0])}
              </div>
              <div
                className={`w-24 h-24 bg-white text-black rounded-lg flex items-center justify-center transition-transform ${
                  isRolling ? "animate-bounce" : ""
                }`}
                style={{ animationDelay: "0.1s" }}
              >
                {getDiceIcon(currentDice[1])}
              </div>
            </div>
            {gameResult && <GameResult result={gameResult} />}
          </div>

          <BetSelector
            betAmount={betAmount}
            setBetAmount={setBetAmount}
            balance={balance}
          />
          <NumberGrid
            selectedBet={selectedBet}
            setSelectedBet={setSelectedBet}
            disabled={isRolling}
          />

          <div className="flex gap-4">
            <button
              onClick={rollDice}
              disabled={
                !selectedBet ||
                betAmount <= 0 ||
                betAmount > balance ||
                isRolling
              }
              className="flex-1 bg-white text-black py-4 px-8 rounded-lg font-bold text-lg hover:bg-white/90 transition-all disabled:opacity-30 disabled:cursor-not-allowed"
            >
              {isRolling ? "ROLLING..." : "ROLL DICE"}
            </button>
            {gameResult && (
              <button
                onClick={resetGame}
                className="bg-white/10 border border-white/20 text-white py-4 px-8 rounded-lg font-bold text-lg hover:bg-white/20 transition-all"
              >
                NEW GAME
              </button>
            )}
          </div>
        </div>
      </main>

      <footer className="border-t border-white/20 py-4 px-4 text-center text-white/40 text-sm">
        <p>Even/Odd: 2x | Lucky 7: 7x | Specific Numbers: 4x</p>
      </footer>
    </div>
  );
}

export default Lucky7Game;
